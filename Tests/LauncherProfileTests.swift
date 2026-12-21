import Foundation

extension CoreTests {
    static func checkLauncherProfile(_ launcher: Local, _ fixture: Runtime) throws {
        let root = launcher.root.appendingPathComponent("unified")
        let standalone = Local(root: root)
        let bay = Local(root: root, loadingBay: true)
        try require(Local.installedGame(at: root) == nil, "no implicit game installation")
        try bay.prepare()
        try fm.createDirectory(at: bay.clientPath.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data([1]).write(to: bay.clientPath)
        let mapping = bay.prefix.appendingPathComponent("dosdevices/c:")
        try fm.createDirectory(at: mapping.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fm.createSymbolicLink(at: mapping, withDestinationURL: bay.drive)
        guard let game = Local.installedGame(at: root) else { throw Problem("Missing installed client") }
        try require(game.prefix.path == bay.prefix.path && game.logs.path == bay.logs.path, "one play profile")
        try require(game.resources.path == standalone.resources.path, "one set of launcher helpers")
        try reject("discovery cannot authorize a modified client") { _ = try game.client() }
        try require(game.selectedRuntime("/saved").path == "/saved", "preserve runtime before installation")
        let path = bay.state.appendingPathComponent("Runtime-SUPER")
        try fm.copyItem(at: fixture.root, to: path)
        try reject("basic runtime in the SUPER directory") { _ = try Runtime(path) }
        let manifest = path.appendingPathComponent("runtime.json")
        let dxmt = ["dllPath": "lib/dxmt", "nativeControl": "v1", "nativeComparison": "v2"]
        var config: [String: Any] = ["graphics": ["dxmt": dxmt]]
        try JSONSerialization.data(withJSONObject: config).write(to: manifest)
        let runtime = try Runtime(game.runtime)
        try require(game.selectedRuntime("/saved").path == path.path, "use the installed runtime for play")
        try require(standalone.runtime.path != path.path, "preserve standalone runtime")
        let env = runtime.environment(game, hud: false, sync: true)
        try require(env["WINEPREFIX"] == bay.prefix.path, "one Wine prefix")
        let panel = try NativeRender(game, runtime: runtime)
        let command = try NativeRender(bay, runtime: runtime)
        try require(try panel.settings().summary == "SUPER 100% · Full frame", "first launch default")
        try panel.select(.off)
        try require(try command.current() == .off, "respect saved OFF")
        try command.select(.on, strength: 75, split: true)
        try require(try panel.settings().summary == "ON 75% · OFF left", "share graphics controls")
        config["environment"] = ["DXMT_IDV_DEPTH": "flow"]
        try JSONSerialization.data(withJSONObject: config).write(to: manifest)
        try reject("experimental depth in the main game") { _ = try Runtime(path) }
        try fm.removeItem(at: mapping)
        try fm.createSymbolicLink(at: mapping, withDestinationURL: launcher.drive)
        try reject("cross-profile drive") { _ = try panel.settings() }
        print("Unified game discovery, runtime selection and saved graphics controls passed.")
    }
}
