import Foundation

extension CoreTests {
    static func checkTestProfile(_ root: URL, _ fixture: Runtime) throws {
        let app = root.appendingPathComponent("Test.app"), place = root.appendingPathComponent("copy")
        let test = TestProfile(root: place, application: app)
        let local = Local(root: place, loadingBay: true, application: app, test: test)
        try require(local.prefix.path == place.path + "/prefix" && local.logs.path == place.path + "/logs", "the copy's own layout")
        try require(TestProfile.of(.main) == nil, "only the test app has a test profile")
        let installed = root.appendingPathComponent("Support/" + Local.supportName)
        try fm.createDirectory(at: installed.appendingPathComponent("loadingbay"), withIntermediateDirectories: true)
        try fm.createSymbolicLink(at: root.appendingPathComponent("link"), withDestinationURL: installed)
        try require(try TestProfile.place(place.path, installed: installed).path == place.path, "a copy of its own")
        for bad in [nil, "copy", installed.path, installed.path + "/loadingbay", installed.path.uppercased(), root.path + "/Support", root.path + "/link/loadingbay"] as [String?] {
            try reject("place \(bad ?? "without a name")") { _ = try TestProfile.place(bad, installed: installed) }
        }
        let env = fixture.environment(local, hud: false, sync: true)
        try require(env["HOME"] == place.path + "/home" && env["TMPDIR"] == place.path + "/tmp/"
                    && env["DXMT_SHADER_CACHE_PATH"] == place.path + "/cache", "own home and caches")
        try require(env["FINEWINE_APP_NAME"] == TestProfile.name && env["WINEPREFIX"] == local.prefix.path, "own name and prefix")
        let usual = Local(root: root, loadingBay: true)
        try require(fixture.environment(usual, hud: false, sync: true)["FINEWINE_APP_NAME"] == nil, "installed app unchanged")
        let plain = try fixture.command(usual, ["a.exe"])
        try require(plain.0 == fixture.loader && plain.1 == ["a.exe"], "installed app starts Wine directly")
        try reject("a test without its sandbox rules") { _ = try fixture.command(local, ["a.exe"]) }
        try fm.createDirectory(at: test.rules.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("(version 1)(allow default)".utf8).write(to: test.rules)
        let boxed = try fixture.command(local, ["a.exe", "b"])
        try require(boxed.0.path == "/usr/bin/sandbox-exec" && boxed.1.suffix(5) == ["-f", test.rules.path, fixture.loader.path, "a.exe", "b"]
                    && boxed.1.prefix(2) == ["-D", "USERHOME=" + fm.homeDirectoryForCurrentUser.path], "Wine inside the sandbox with its rules")
        try require(boxed.1.contains { $0.hasPrefix("CACHE=/private/var/") && !$0.hasSuffix("/") }, "real path of the cache folder")
        try TestProfile.checkAlone("/usr/bin/login\nwine notepad.exe")
        try reject("a second copy of the game") { try TestProfile.checkAlone("x\nC:\\IDV-Check\\DWRG.exe") }
        try checkSceneEffects(local, fixture)
        print("Test profile, its sandbox and the scene effects passed.")
    }

    static func checkSceneEffects(_ local: Local, _ fixture: Runtime) throws {
        try require(SceneControl(local, runtime: fixture) == nil, "no effects without a runtime that has them")
        let manifest = fixture.root.appendingPathComponent("runtime.json")
        let before = try Data(contentsOf: manifest)
        defer { try? before.write(to: manifest) }
        var config = try JSONSerialization.jsonObject(with: before) as! [String: Any]
        config["environment"] = ["DXMT_IDV_CONTROL": "$" + "{prefix}/drive_c/idv-effects.txt"]
        try JSONSerialization.data(withJSONObject: config).write(to: manifest)
        try require(SceneControl(local, runtime: try Runtime(fixture.root)) == nil, "no switches for effects that the runtime locks")
        var graphics = config["graphics"] as! [String: [String: Any]]
        graphics["dxmt"]!["sceneEffects"] = "v1"
        config["graphics"] = graphics
        try JSONSerialization.data(withJSONObject: config).write(to: manifest)
        try fm.createDirectory(at: local.drive, withIntermediateDirectories: true)
        guard let control = SceneControl(local, runtime: try Runtime(fixture.root)) else { throw Problem("Failed: find the effects") }
        let usual = Local(root: local.root, loadingBay: true)
        try require(SceneControl(usual, runtime: try Runtime(fixture.root)) == nil, "no switches outside a test app")
        try require(control.file.path == local.drive.path + "/idv-effects.txt", "the file that the renderer reads")
        var state = try control.load()
        try require(state.on.isEmpty && state.amounts == ["shadow": 70, "wet": 50, "glow": 50, "haze": 50], "everything off at first")
        try Data("material = x.pack\nshadow = 30 # less\nwet = 900\nglow = +5\nlate = off\nlamps = maybe\nshadows = on # note\n# shafts = on\n".utf8).write(to: control.file)
        state = try control.load()
        try require(state.on == ["shadows"] && state.amounts["shadow"] == 30 && state.amounts["wet"] == 50 && state.amounts["glow"] == 50, "read what another tool wrote")
        state = try control.change { $0.on = ["shafts", "late"]; $0.amounts["haze"] = 100 }
        try require(state.on == ["shafts", "late"], "the new state comes back")
        let text = try String(contentsOf: control.file, encoding: .utf8)
        try require(text.hasPrefix("material = x.pack\n") && text.contains("\nshadows = off\n") && text.contains("\nshafts = on\nhaze = 100\n"),
                    "keep foreign lines and write ours")
        for name in SceneEffects.all.flatMap({ [$0.key, $0.amount].compactMap { $0 } }) {
            try require(text.split(separator: "\n").filter { $0.hasPrefix(name + " = ") }.count == 1, "one line for \(name)")
        }
        try require(try control.load() == state, "read back")
        try require(try fm.attributesOfItem(atPath: control.file.path)[.posixPermissions] as? Int == 0o600, "private file")
        try Data(text.replacingOccurrences(of: "lamps = off", with: "lamps = on").utf8).write(to: control.file)
        try require(try control.change { $0.amounts["shadow"] = 10 }.on.contains("lamps"), "keep what another tool has changed meanwhile")
        try require(try fm.contentsOfDirectory(atPath: local.drive.path) == ["idv-effects.txt"], "no draft left")
        try Data([0x73, 0xff, 0x0a]).write(to: control.file)
        try reject("a file that is no text") { _ = try control.load() }
        try Data(repeating: 65, count: SceneEffects.limit + 1).write(to: control.file)
        try reject("a file that the renderer would not read") { _ = try control.load() }
        try fm.removeItem(at: control.file)
        try fm.createSymbolicLink(at: control.file, withDestinationURL: manifest)
        try reject("a link instead of the file") { try control.change { $0.on = [] } }
        try fm.removeItem(at: control.file)
        try fm.linkItem(at: manifest, to: control.file)
        try reject("a second name of another file") { try control.change { $0.on = [] } }
    }
}
