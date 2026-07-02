import AppKit

final class Clipboard {
    static let shared = Clipboard()
    private init() {}

    typealias Hook = (HistoryItem) -> Void
    private var hooks: [Hook] = []
    private var timer: Timer?
    private var lastChangeCount: Int = NSPasteboard.general.changeCount

    private let supportedTypes: [NSPasteboard.PasteboardType] = [
        .string, .rtf, .html, .tiff, .png, .fileURL
    ]
    private let ignoredTypes: Set<String> = [
        "org.pastebar.fromApp",
        "com.apple.is-remote-clipboard",
        "com.apple.conceal"
    ]

    func onNewCopy(_ hook: @escaping Hook) { hooks.append(hook) }

    func start() {
        let interval = max(0.1, UserDefaults.standard.double(forKey: "clipboardInterval").isZero
                          ? 0.5
                          : UserDefaults.standard.double(forKey: "clipboardInterval"))
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.check()
        }
    }

    func restart() {
        timer?.invalidate()
        start()
    }

    func copy(_ item: HistoryItem, removeFormatting: Bool = false) {
        let pb = NSPasteboard.general
        pb.clearContents()
        var contents = item.contents
        if removeFormatting {
            contents = contents.filter { $0.type == NSPasteboard.PasteboardType.string.rawValue }
        }
        for content in contents {
            if let data = content.data {
                pb.setData(data, forType: NSPasteboard.PasteboardType(content.type))
            }
        }
        pb.setData(Data(), forType: NSPasteboard.PasteboardType("org.pastebar.fromApp"))
        lastChangeCount = pb.changeCount
    }

    func paste() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            let src = CGEventSource(stateID: .combinedSessionState)
            let down = CGEvent(keyboardEventSource: src, virtualKey: 9, keyDown: true)
            let up   = CGEvent(keyboardEventSource: src, virtualKey: 9, keyDown: false)
            down?.flags = .maskCommand
            up?.flags   = .maskCommand
            down?.post(tap: .cgSessionEventTap)
            up?.post(tap: .cgSessionEventTap)
        }
    }

    // MARK: - Private

    private func check() {
        let pb = NSPasteboard.general
        guard pb.changeCount != lastChangeCount else { return }
        lastChangeCount = pb.changeCount

        let types = Set(pb.types?.map { $0.rawValue } ?? [])
        guard !types.isEmpty else { return }
        guard types.isDisjoint(with: ignoredTypes) else { return }

        var contents: [ItemContent] = []
        for pbItem in pb.pasteboardItems ?? [] {
            for type in pbItem.types {
                guard !type.rawValue.hasPrefix("dyn.") else { continue }
                guard !ignoredTypes.contains(type.rawValue) else { continue }
                guard supportedTypes.contains(type) else { continue }
                if let data = pbItem.data(forType: type) {
                    contents.append(ItemContent(type: type.rawValue, data: data))
                }
            }
        }

        guard !contents.isEmpty else { return }

        // Skip empty strings
        if let textContent = contents.first(where: { $0.type == NSPasteboard.PasteboardType.string.rawValue }),
           let data = textContent.data,
           let str = String(data: data, encoding: .utf8),
           str.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return
        }

        let item = HistoryItem(contents: contents)
        item.application = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        item.title = item.buildTitle()

        DispatchQueue.main.async { [weak self] in
            self?.hooks.forEach { $0(item) }
        }
    }
}
