import AppKit

extension CoreTests {
    @MainActor
    static func checkMenu(_ control: NativeRender) throws {
        _ = NSApplication.shared
        let owner = NativeMenu(control: control)
        let menu = NSMenu()
        try control.select(.superMode, strength: 72, split: false)
        owner.menuNeedsUpdate(menu)
        try require(menu.item(withTitle: "SUPER")?.state == .on, "menu reflects existing request")
        func press(_ title: String) throws {
            guard let option = menu.item(withTitle: title), option.isEnabled, option.action != nil,
                  option.target === owner else { throw Problem("Missing menu action \(title)") }
            menu.performActionForItem(at: menu.index(of: option))
            owner.menuNeedsUpdate(menu)
        }
        for mode in [NativeMode.off, .on, .superMode] {
            try press(mode.rawValue.uppercased())
            let state = try control.settings()
            try require(state.mode == mode && state.strength == 72 && !state.split, "menu preserves strength")
            try require(menu.items.filter { $0.state == .on }.count == 1, "single mode checked")
        }
        try press("Split · OFF left")
        try require(try control.settings().split, "split from menu")
        try control.select(.on, strength: 42)
        owner.menuNeedsUpdate(menu)
        try require(menu.item(withTitle: "ON")?.state == .on && menu.items.first?.title.contains("42%") == true,
                    "menu refreshes after external change")
        try press("OFF")
        let final = try control.settings()
        try require(final.mode == .off && final.split && final.strength == 42, "mode preserves latest controls")
        if control.contact {
            try press("SUPER")
            try press("SSAO")
            let contact = try control.settings()
            try require(contact.ssao && contact.split && contact.strength == 42 &&
                        menu.item(withTitle: "SSAO")?.state == .on, "SSAO does not reset comparison")
            try press("SSAO")
            try require(try !control.settings().ssao, "SSAO can be switched off in play")
        } else {
            try require(menu.item(withTitle: "SSAO") == nil, "no unsupported toggle")
        }
        print("Menu bar mode selection, split and launcher synchronization passed.")
    }
}
