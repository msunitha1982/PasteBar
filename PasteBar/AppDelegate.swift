import AppKit
import Carbon

// MARK: - AppDelegate

final class AppDelegate: NSObject, NSApplicationDelegate {

    static weak var shared: AppDelegate!

    let menu = MaccyMenu(title: "PasteBar")
    private var statusItem: NSStatusItem!

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory) // no Dock icon
        AppDelegate.shared = self
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusBar()
        setupHotKey()
        setupClipboard()
    }

    func applicationWillTerminate(_ notification: Notification) {
        if UserDefaults.standard.bool(forKey: "clearOnQuit") {
            History.shared.clear()
        }
    }

    // MARK: - Status bar

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button {
            btn.image = NSImage(systemSymbolName: "doc.on.clipboard",
                                accessibilityDescription: "PasteBar")
            btn.image?.isTemplate = true
            btn.action = #selector(statusClicked)
            btn.target = self
            btn.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    @objc private func statusClicked() {
        menu.show(near: statusItem.button)
    }

    // MARK: - Hotkey ⌘⇧V

    private func setupHotKey() {
        HotKey.shared.onPress = { [weak self] in
            DispatchQueue.main.async {
                self?.menu.show(near: self?.statusItem.button)
            }
        }
        HotKey.shared.register()
    }

    // MARK: - Clipboard

    private func setupClipboard() {
        Clipboard.shared.onNewCopy { item in
            History.shared.add(item)
        }
        History.shared.load()
        Clipboard.shared.start()
    }
}
