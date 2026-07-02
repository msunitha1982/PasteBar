import AppKit

final class PreferencesWindow: NSWindowController {
    static let shared = PreferencesWindow()

    private init() {
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 440, height: 320),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "PasteBar Preferences"
        win.contentViewController = PreferencesViewController()
        win.center()
        super.init(window: win)
    }
    required init?(coder: NSCoder) { fatalError() }

    func show() {
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

// MARK: - PreferencesViewController

final class PreferencesViewController: NSViewController {

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 440, height: 320))
        buildUI()
    }

    private func buildUI() {
        let grid = NSGridView()
        grid.translatesAutoresizingMaskIntoConstraints = false
        grid.columnSpacing = 12
        grid.rowSpacing    = 10

        func label(_ s: String) -> NSTextField { NSTextField(labelWithString: s) }

        // History size
        let sizeField = NSTextField()
        sizeField.stringValue = "\(max(200, UserDefaults.standard.integer(forKey: "historySize")))"
        sizeField.isEditable = true
        sizeField.usesSingleLineMode = true
        sizeField.action = #selector(sizeChanged(_:))
        sizeField.target = self
        sizeField.tag = 1
        grid.addRow(with: [label("History size:"), sizeField])

        // Paste by default
        let pasteCheck = NSButton(checkboxWithTitle: "Auto-paste on select (simulates ⌘V)", target: self, action: #selector(checkChanged(_:)))
        pasteCheck.state = UserDefaults.standard.bool(forKey: "pasteByDefault") ? .on : .off
        pasteCheck.tag = 2
        grid.addRow(with: [NSGridCell.emptyContentView, pasteCheck])

        // Clear on quit
        let clearCheck = NSButton(checkboxWithTitle: "Clear history on quit", target: self, action: #selector(checkChanged(_:)))
        clearCheck.state = UserDefaults.standard.bool(forKey: "clearOnQuit") ? .on : .off
        clearCheck.tag = 3
        grid.addRow(with: [NSGridCell.emptyContentView, clearCheck])

        // Hotkey note
        let hotkeyLabel = NSTextField(labelWithString: "Global hotkey:  ⌘⇧V  (hard-coded, restart to take effect)")
        hotkeyLabel.textColor = .secondaryLabelColor
        hotkeyLabel.font = .systemFont(ofSize: 11)
        grid.addRow(with: [NSGridCell.emptyContentView, hotkeyLabel])

        // Storage path
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let storagePath = support.appendingPathComponent("PasteBar/history.json").path
        let pathLabel = NSTextField(labelWithString: storagePath)
        pathLabel.textColor = .secondaryLabelColor
        pathLabel.font = .systemFont(ofSize: 10)
        pathLabel.lineBreakMode = .byTruncatingMiddle
        grid.addRow(with: [label("Storage:"), pathLabel])

        // Clear all button
        let clearAll = NSButton(title: "Clear All History", target: self, action: #selector(clearAll))
        clearAll.bezelStyle = .rounded
        clearAll.contentTintColor = .systemRed
        grid.addRow(with: [NSGridCell.emptyContentView, clearAll])

        view.addSubview(grid)
        NSLayoutConstraint.activate([
            grid.topAnchor.constraint(equalTo: view.topAnchor, constant: 24),
            grid.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            grid.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])
    }

    @objc private func sizeChanged(_ sender: NSTextField) {
        let v = Int(sender.stringValue) ?? 200
        UserDefaults.standard.set(v, forKey: "historySize")
    }

    @objc private func checkChanged(_ sender: NSButton) {
        let on = sender.state == .on
        switch sender.tag {
        case 2: UserDefaults.standard.set(on, forKey: "pasteByDefault")
        case 3: UserDefaults.standard.set(on, forKey: "clearOnQuit")
        default: break
        }
    }

    @objc private func clearAll() {
        let a = NSAlert()
        a.messageText = "Clear All History?"
        a.informativeText = "This cannot be undone."
        a.addButton(withTitle: "Clear All")
        a.addButton(withTitle: "Cancel")
        if a.runModal() == .alertFirstButtonReturn {
            History.shared.clearAll()
        }
    }
}
