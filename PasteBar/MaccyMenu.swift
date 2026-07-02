import AppKit

// MARK: - SearchTextField
// Intercepts ↑ ↓ Enter Esc and re-posts them as real NSMenu navigation events

final class SearchTextField: NSTextField {

    var onArrowUp:   (() -> Void)?
    var onArrowDown: (() -> Void)?
    var onEnter:     (() -> Void)?
    var onEscape:    (() -> Void)?

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 126: onArrowUp?()   // ↑
        case 125: onArrowDown?() // ↓
        case 36, 76: onEnter?()  // Return / Enter
        case 53: onEscape?()     // Esc
        default: super.keyDown(with: event)
        }
    }

    // Accept first responder so the menu gives us keyboard focus
    override var acceptsFirstResponder: Bool { true }

    // Don't let the field editor swallow arrow/enter — handle them ourselves
    override func doCommand(by selector: Selector) {
        switch selector {
        case #selector(moveUp(_:)):           onArrowUp?()
        case #selector(moveDown(_:)):         onArrowDown?()
        case #selector(insertNewline(_:)):    onEnter?()
        case #selector(cancelOperation(_:)): onEscape?()
        default: super.doCommand(by: selector)
        }
    }
}

// MARK: - MaccyMenu

final class MaccyMenu: NSMenu, NSMenuDelegate {

    // MARK: State
    private let searchTextField = SearchTextField()
    private var selectedIndex: Int = 0   // index into historyMenuItems
    private var historyMenuItems: [NSMenuItem] = []
    private var isOpen = false
    private var historyToken: NSObjectProtocol?

    // Separators stored so we can find them
    private var topSeparatorIndex: Int = 1
    private var bottomSeparatorIndex: Int = 2

    // MARK: - Init

    override init(title: String) {
        super.init(title: title)
        delegate = self
        autoenablesItems = false
        buildStructure()

        historyToken = NotificationCenter.default.addObserver(
            forName: History.didChange, object: nil, queue: .main
        ) { [weak self] _ in
            guard self?.isOpen == true else { return }
            self?.rebuildHistory()
        }
    }

    required init(coder: NSCoder) { fatalError() }

    deinit {
        if let t = historyToken { NotificationCenter.default.removeObserver(t) }
    }

    // MARK: - Build static structure

    private func buildStructure() {
        // Item 0: header with title + search field
        let headerItem = NSMenuItem()
        headerItem.view = makeHeaderView()
        addItem(headerItem)                      // index 0

        addItem(.separator())                    // index 1  ← topSeparatorIndex
        // history items go here dynamically
        addItem(.separator())                    // index 2  ← bottomSeparatorIndex (shifts up)

        addFooter("Clear",         key: "",  mod: [.option, .command], sel: #selector(clearHistory))
        addFooter("Preferences…",  key: ",", mod: [.command],          sel: #selector(openPrefs))
        addFooter("About",         key: "",  mod: [],                  sel: #selector(openAbout))
        addFooter("Quit",          key: "q", mod: [.command],          sel: #selector(quitApp))
    }

    private func addFooter(_ t: String, key: String, mod: NSEvent.ModifierFlags, sel: Selector) {
        let i = NSMenuItem(title: t, action: sel, keyEquivalent: key)
        i.keyEquivalentModifierMask = mod
        i.target = self
        addItem(i)
    }

    // MARK: - Header view

    private func makeHeaderView() -> NSView {
        let w: CGFloat = 300
        let container = NSView(frame: NSRect(x: 0, y: 0, width: w, height: 24))

        let label = NSTextField(labelWithString: "PasteBar")
        label.font = .systemFont(ofSize: 13, weight: .semibold)
        label.frame = NSRect(x: 14, y: 3, width: 68, height: 18)
        container.addSubview(label)

        // Configure search field
        searchTextField.placeholderString = "type to search..."
        searchTextField.font = .systemFont(ofSize: 13)
        searchTextField.isBezeled = false
        searchTextField.isBordered = false
        searchTextField.drawsBackground = false
        searchTextField.focusRingType = .none
        searchTextField.cell?.wraps = false
        searchTextField.cell?.isScrollable = true
        searchTextField.frame = NSRect(x: 86, y: 3, width: w - 86 - 12, height: 18)
        searchTextField.delegate = self

        // Wire keyboard callbacks
        searchTextField.onArrowDown = { [weak self] in self?.moveSelection(by: +1) }
        searchTextField.onArrowUp   = { [weak self] in self?.moveSelection(by: -1) }
        searchTextField.onEnter     = { [weak self] in self?.selectCurrent() }
        searchTextField.onEscape    = { [weak self] in self?.cancelTracking() }

        container.addSubview(searchTextField)
        return container
    }

    // MARK: - Rebuild history items

    private func rebuildHistory() {
        // Remove old dynamic items (between topSep and bottomSep)
        let top = topSeparatorIndex
        // bottomSeparator shifts as items were added; find it
        var bot = -1
        for i in (top + 1 ..< items.count) {
            if items[i].isSeparatorItem { bot = i; break }
        }
        guard bot > top else { return }

        // Delete everything between separators
        for _ in (top + 1 ..< bot) { removeItem(at: top + 1) }

        // Insert fresh items
        let filtered = History.shared.filtered
        historyMenuItems = []
        var unpinnedCount = 0
        var insertAt = top + 1

        for item in filtered {
            let isPinned = item.pin != nil
            let mi = makeHistoryItem(item,
                                     shortcutIdx: isPinned ? nil : (unpinnedCount < 9 ? unpinnedCount : nil))
            insertItem(mi, at: insertAt)
            historyMenuItems.append(mi)
            insertAt += 1
            if !isPinned { unpinnedCount += 1 }
        }

        if filtered.isEmpty {
            let empty = NSMenuItem(title: "No clipboard history", action: nil, keyEquivalent: "")
            empty.isEnabled = false
            insertItem(empty, at: insertAt)
            historyMenuItems.append(empty)
        }

        // Clamp selection and refresh highlight
        selectedIndex = min(selectedIndex, max(historyMenuItems.count - 1, 0))
        refreshHighlight()
    }

    private func makeHistoryItem(_ item: HistoryItem, shortcutIdx: Int?) -> NSMenuItem {
        let bullet = item.pin != nil ? "• " : ""
        var title = item.title.isEmpty ? "(image)" : item.title
        title = title.components(separatedBy: .newlines).joined(separator: " ")
        if title.count > 60 { title = String(title.prefix(60)) + "…" }

        let key = shortcutIdx.map { "\($0 + 1)" } ?? ""
        let mi = NSMenuItem(title: bullet + title,
                            action: #selector(historyChosen(_:)),
                            keyEquivalent: key)
        mi.keyEquivalentModifierMask = .command
        mi.target = self
        mi.representedObject = item
        mi.isEnabled = true

        // Icon
        if let img = item.image {
            let thumb = NSImage(size: NSSize(width: 20, height: 15))
            thumb.lockFocus()
            img.draw(in: NSRect(x: 0, y: 0, width: 20, height: 15),
                     from: .zero, operation: .copy, fraction: 1.0)
            thumb.unlockFocus()
            mi.image = thumb
        } else if let bid = item.application,
                  let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bid) {
            let icon = NSWorkspace.shared.icon(forFile: url.path)
            icon.size = NSSize(width: 16, height: 16)
            mi.image = icon
        }

        return mi
    }

    // MARK: - Selection / highlight

    private func moveSelection(by delta: Int) {
        let count = historyMenuItems.count
        guard count > 0 else { return }
        selectedIndex = min(max(selectedIndex + delta, 0), count - 1)
        refreshHighlight()
    }

    private func refreshHighlight() {
        guard !historyMenuItems.isEmpty,
              selectedIndex < historyMenuItems.count else { return }
        for (i, mi) in historyMenuItems.enumerated() {
            mi.state = (i == selectedIndex) ? .on : .off
        }
    }

    private func selectCurrent() {
        guard !historyMenuItems.isEmpty,
              selectedIndex < historyMenuItems.count else { return }
        let mi = historyMenuItems[selectedIndex]
        cancelTracking()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            guard let self = self,
                  let idx = self.items.firstIndex(of: mi) else { return }
            self.performActionForItem(at: idx)
        }
    }

    // MARK: - Show

    func show(near _: NSStatusBarButton? = nil) {
        searchTextField.stringValue = ""
        History.shared.search("")
        selectedIndex = 0
        isOpen = true
        rebuildHistory()

        // Pop at mouse cursor
        let pt = NSEvent.mouseLocation
        popUp(positioning: nil, at: pt, in: nil)
    }

    func toggle(near button: NSStatusBarButton?) { show(near: button) }

    // MARK: - NSMenuDelegate

    func menuWillOpen(_ menu: NSMenu) {
        isOpen = true
        selectedIndex = 0
        rebuildHistory()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let sf = self?.searchTextField else { return }
            sf.window?.makeFirstResponder(sf)
        }
    }

    func menuDidClose(_ menu: NSMenu) {
        isOpen = false
        History.shared.search("")
    }

    // MARK: - Item action

    @objc private func historyChosen(_ sender: NSMenuItem) {
        guard let item = sender.representedObject as? HistoryItem else { return }
        copyItem(item)
    }

    private func copyItem(_ item: HistoryItem) {
        Clipboard.shared.copy(item)
        item.lastCopiedAt = Date()
        item.numberOfCopies += 1
        History.shared.save()
    }

    // MARK: - Footer actions

    @objc private func clearHistory() {
        let a = NSAlert()
        a.messageText     = "Clear History?"
        a.informativeText = "All unpinned items will be removed."
        a.addButton(withTitle: "Clear")
        a.addButton(withTitle: "Cancel")
        if a.runModal() == .alertFirstButtonReturn { History.shared.clear() }
    }

    @objc private func openPrefs()  { PreferencesWindow.shared.show() }
    @objc private func openAbout()  { NSApp.activate(ignoringOtherApps: true); NSApp.orderFrontStandardAboutPanel(nil) }
    @objc private func quitApp()    { NSApp.terminate(nil) }
}

// MARK: - NSTextFieldDelegate (live search)

extension MaccyMenu: NSTextFieldDelegate {
    func controlTextDidChange(_ obj: Notification) {
        History.shared.search(searchTextField.stringValue)
        selectedIndex = 0
        rebuildHistory()
    }
}
