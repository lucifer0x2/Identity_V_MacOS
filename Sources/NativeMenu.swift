import AppKit

// No activation or global key monitor. Read the shared request each time the
// menu opens, including edits made by the launcher or CLI in the background.
@MainActor
final class NativeMenu: NSObject, NSMenuDelegate {
    private let control: NativeRender
    private var item: NSStatusItem?
    private var lastError: String?

    init(control: NativeRender) {
        self.control = control
    }

    func install() {
        guard item == nil, control.comparison else { return }
        let entry = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        entry.button?.title = control.local.test == nil ? "IDV" : "IDV Test"
        entry.button?.toolTip = "Identity V · Native SDR"
        let menu = NSMenu(title: "Identity V")
        menu.delegate = self
        entry.menu = menu
        item = entry
    }

    func remove() {
        guard let item else { return }
        NSStatusBar.system.removeStatusItem(item)
        self.item = nil
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.autoenablesItems = false
        do {
            let state = try control.settings()
            note("Identity V · Strength \(state.strength)%", in: menu)
            if let lastError { note(lastError, in: menu) }
            for mode in NativeMode.allCases {
                let option = menu.addItem(withTitle: mode.rawValue.uppercased(),
                                          action: #selector(selectMode(_:)), keyEquivalent: "")
                option.target = self
                option.representedObject = mode.rawValue
                option.state = mode == state.mode ? .on : .off
            }
            menu.addItem(.separator())
            let split = menu.addItem(withTitle: "Split · OFF left", action: #selector(toggleSplit), keyEquivalent: "")
            split.target = self
            split.state = state.split ? .on : .off
            if control.supportsDetail {
                let detail = menu.addItem(withTitle: "Detail", action: #selector(toggleDetail), keyEquivalent: "")
                detail.target = self
                detail.state = state.detail ? .on : .off
            }
            if control.graphics {
                for index in 1...2 {
                    let option = menu.addItem(withTitle: NativeSettings.scalers[index],
                                              action: #selector(toggleAnime(_:)), keyEquivalent: "")
                    option.target = self
                    option.tag = index
                    option.state = state.anime == index ? .on : .off
                }
            }
            if control.contact {
                for name in control.shadowSelection ? ["SSAO", "NNAO"] : [state.shadowName] {
                    let option = menu.addItem(withTitle: name, action: #selector(toggleShadow(_:)), keyEquivalent: "")
                    option.target = self
                    option.state = state.ssao && state.shadowName == name ? .on : .off
                }
                if state.ssao || !control.shadowSelection { note(state.contactReport, in: menu) }
            }
            note(state.effective, in: menu)
        } catch {
            note(error.localizedDescription, in: menu)
        }
    }

    private func note(_ title: String, in menu: NSMenu) {
        menu.addItem(withTitle: title, action: nil, keyEquivalent: "").isEnabled = false
    }

    @objc private func selectMode(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? String, let mode = NativeMode(rawValue: value) else { return }
        apply { try control.select(mode) }
    }

    @objc private func toggleSplit() {
        apply { try control.select(nil, split: !control.settings().split) }
    }

    @objc private func toggleDetail() {
        apply { try control.select(nil, detail: !control.settings().detail) }
    }

    @objc private func toggleAnime(_ sender: NSMenuItem) {
        apply { try control.select(nil, anime: control.settings().anime == sender.tag ? 0 : sender.tag) }
    }

    @objc private func toggleShadow(_ sender: NSMenuItem) {
        apply {
            let current = try control.settings()
            try control.select(nil, ssao: !current.ssao || current.shadowName != sender.title,
                               classic: control.shadowSelection && sender.title == "SSAO")
        }
    }

    private func apply(_ action: () throws -> Void) {
        do {
            try action()
            lastError = nil
        } catch {
            lastError = error.localizedDescription
            NSSound.beep()
        }
    }
}
