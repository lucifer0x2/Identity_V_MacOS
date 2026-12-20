import Foundation

func require(_ value: @autoclosure () throws -> Bool, _ label: String) throws {
    if try !value() { throw Problem("Failed: \(label)") }
}

func reject(_ label: String, _ attempt: () throws -> Void) throws {
    do { try attempt() } catch { return }
    throw Problem("Should reject: \(label)")
}

@main
struct CoreTests {
    static let fm = FileManager.default

    static func main() throws {
        if URL(fileURLWithPath: CommandLine.arguments[0]).lastPathComponent == "wine" {
            // Native test double. It only returns the probe's expected status.
            guard ProcessInfo.processInfo.environment["WINEPREFIX"] != nil else { exit(1) }
            let renderer = ProcessInfo.processInfo.environment["DXMT_LOG_PATH"]
            switch URL(fileURLWithPath: CommandLine.arguments[1]).lastPathComponent {
            case "check-386.exe": exit(renderer == nil ? 37 : 1)
            case "check-amd64.exe": exit(renderer == nil ? 38 : 1)
            case "App.exe": exit(renderer?.hasSuffix(".dxmt") == true ? 0 : 1)
            case "LoadingBayLauncher.exe":
                let env = ProcessInfo.processInfo.environment
                guard env["WINEPREFIX"]?.hasSuffix("/loadingbay/prefix") == true,
                      env["FINEWINE_VULKAN_DRIVER"] == "kosmickrisp",
                      CommandLine.arguments.last == "loadingbay://mygame/?gameId=40" else { exit(1) }
                exit(0)
            default: exit(1)
            }
        }
        let tmp = fm.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: tmp) }
        let local = Local(root: tmp)
        try local.prepare()
        try checkPE(local)
        try checkRuntime(local)
        try checkReleases()
        try checkFrames()
        let link = "loadingbay://mygame?code=demo&state=test"
        try require(LoginLink(URL(string: link)!) != nil, "official login route")
        for bad in [link + "&state=x", link + "#x", link + "%0a", "loadingbay://mygame?gameId=40",
                    "loadingbay://other?code=x&state=x", "loadingbay://mygame?code=&state=x"] {
            try require(LoginLink(URL(string: bad)!) == nil, "invalid login link")
        }
        print("Local storage, runtime validation, release selection and frame analysis passed.")
    }

    static func checkPE(_ local: Local) throws {
        try fm.createDirectory(at: local.drive, withIntermediateDirectories: true)
        let target = local.drive.appendingPathComponent("Loading Bay/App.exe")
        try fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data([77,90]).write(to: target)
        try reject("truncated PE") { _ = try Local.machine(target) }
        var header = Data(repeating: 0, count: 64)
        header[0] = 77
        header[1] = 90
        header[60] = 64
        header.append(contentsOf: [80,69,0,0,76,1])
        try header.write(to: target)
        try local.saveGame(target)
        try require(try local.game().path == target.path, "relative launch path with spaces")
        try header.write(to: local.installer)
        try reject("modified installer") { try local.verifyInstaller() }
        try reject("missing standalone installer") { try local.verifyInstaller(standalone: true) }
        try fm.createDirectory(at: local.standaloneInstaller.deletingLastPathComponent(), withIntermediateDirectories: true)
        try header.write(to: local.standaloneInstaller)
        try reject("modified standalone installer") { try local.verifyInstaller(standalone: true) }
        try require(Local.standaloneDigest != Local.installerDigest, "distinct installer pins")
        let link = local.drive.appendingPathComponent("outside.exe")
        try fm.createSymbolicLink(at: link, withDestinationURL: local.installer)
        try reject("escape via symlink") { try local.saveGame(link) }
        try reject("outside prefix") { try local.saveGame(local.installer) }
    }

    static func checkProfiles(_ local: Local, _ runtime: Runtime) throws {
        let original = try local.game()
        let bay = Local(root: local.root, loadingBay: true)
        try bay.prepare()
        try require(bay.prefix != local.prefix && bay.logs != local.logs, "separate prefix and logs")
        try require(bay.runtime == local.runtime, "shared runtime")
        try reject("no fallback to original") { _ = try bay.game() }
        try reject("cross-profile selection") { try bay.saveGame(original) }
        let path = bay.drive.appendingPathComponent("LoadingBay/LoadingBayLauncher.exe")
        try fm.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
        var header = try Data(contentsOf: original)
        try header.write(to: path)
        try bay.saveGame(path)
        try reject("wrong launcher architecture") { _ = try bay.game() }
        header[68] = 0x64
        header[69] = 0x86
        try header.write(to: path)
        try require(try bay.game().path == path.path, "LoadingBay selection")
        let runner = Runner(local: bay, runtime: runtime, hud: false, sync: true)
        _ = try runner.perform(.play)
        try require(try fm.contentsOfDirectory(atPath: bay.logs.path).count == 1, "profile log")
        try require(try Local(root: local.root).game() == original, "rollback to original")
        let mapping = bay.prefix.appendingPathComponent("dosdevices/c:")
        try fm.createDirectory(at: mapping.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fm.createSymbolicLink(at: mapping, withDestinationURL: bay.drive)
        try reject("client in standalone profile") { _ = try local.client() }
        try reject("no client fallback") { _ = try runner.perform(.client) }
        try fm.createDirectory(at: bay.clientPath.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fm.createSymbolicLink(at: bay.clientPath, withDestinationURL: path)
        try reject("redirected client") { _ = try bay.client() }
        try fm.removeItem(at: bay.clientPath)
        try header.write(to: bay.clientPath)
        try reject("modified client") { _ = try runner.perform(.client) }
        try require(try bay.game().path == path.path, "saved launcher unchanged")
        let lock = try runner.lockClient(bay.clientPath)
        try reject("duplicate client") { _ = try runner.lockClient(bay.clientPath) }
        try lock.close()
        try runner.lockClient(bay.clientPath).close()
        try fm.removeItem(at: mapping)
        try fm.createSymbolicLink(at: mapping, withDestinationURL: local.drive)
        try reject("wrong C: mapping") { try bay.prepare() }
        try fm.removeItem(at: mapping)
        try fm.removeItem(at: bay.drive)
        try fm.createSymbolicLink(at: bay.drive, withDestinationURL: local.drive)
        try reject("shared drive symlink") { try bay.prepare() }
    }

    static func checkRuntime(_ local: Local) throws {
        let folder = local.state.appendingPathComponent("fixture-runtime")
        let bin = folder.appendingPathComponent("bin")
        try fm.createDirectory(at: bin, withIntermediateDirectories: true)
        try Data(#"{"graphics":{"dxmt":{"dllPath":"lib/dxmt"}},"environment":{"WINEPREFIX":"/bad","FEX_TEST":"yes"}}"#.utf8)
            .write(to: folder.appendingPathComponent("runtime.json"))
        let intel = Data([207,250,237,254,7,0,0,1,0,0,0,0,2,0,0,0])
        let a64 = Data([207,250,237,254,12,0,0,1,0,0,0,0,2,0,0,0])
        let loader = bin.appendingPathComponent("wine")
        let server = bin.appendingPathComponent("wineserver")
        for path in [loader, server] {
            try a64.write(to: path)
            try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: path.path)
        }
        let fex = folder.appendingPathComponent("lib/wine/aarch64-windows")
        try fm.createDirectory(at: fex, withIntermediateDirectories: true)
        for file in ["xtajit.dll", "xtajit64.dll"] {
            try Data([1]).write(to: fex.appendingPathComponent(file))
        }
        try reject("missing DXMT") { _ = try Runtime(folder) }
        let dxmt = folder.appendingPathComponent("lib/dxmt")
        for arch in ["i386-windows", "aarch64-windows"] {
            let dir = dxmt.appendingPathComponent(arch)
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            for module in ["dxgi.dll", "d3d11.dll"] {
                try reject("incomplete DXMT") { _ = try Runtime(folder) }
                try Data([1]).write(to: dir.appendingPathComponent(module))
            }
        }
        let runtime = try Runtime(folder)
        let env = runtime.environment(local, hud: true, sync: false)
        try require(env["WINEDLLPATH"] == dxmt.path, "DXMT priority")
        try require(env["WINEPREFIX"] == local.prefix.path && env["WINESERVER"] == server.path, "prefix")
        try require(env["WINEMSYNC"] == "0" && env["MTL_HUD_LOG_ENABLED"] == "1", "profile options")
        try require(env["FEX_TEST"] == "yes" && env["DYLD_INSERT_LIBRARIES"] == nil, "environment")
        for path in [loader, server] {
            try intel.write(to: path)
            try reject("Intel executable") { _ = try Runtime(folder) }
            try a64.write(to: path)
        }
        try reject("invalid code signature") { try runtime.verifySignatures() }
        for path in [loader, server] {
            try fm.removeItem(at: path)
            try fm.copyItem(at: URL(fileURLWithPath: CommandLine.arguments[0]), to: path)
        }
        try fm.createDirectory(at: local.resources, withIntermediateDirectories: true)
        for arch in ["386", "amd64"] {
            let file = "check-\(arch).exe"
            let url = URL(fileURLWithPath: fm.currentDirectoryPath)
                .appendingPathComponent("IdentityV.app/Contents/Resources/" + file)
            try fm.copyItem(at: url, to: local.resources.appendingPathComponent(file))
        }
        let runner = Runner(local: local, runtime: try Runtime(folder), hud: false, sync: true)
        try reject("unverified standalone launch") { _ = try runner.perform(.standalone) }
        try require(try fm.contentsOfDirectory(atPath: local.logs.path).isEmpty, "reject before starting probes")
        _ = try runner.perform(.check)
        try reject("unexpected game exit") { _ = try runner.perform(.play) }
        let mappings = local.prefix.appendingPathComponent("dosdevices")
        try fm.createDirectory(at: mappings, withIntermediateDirectories: true)
        try fm.createSymbolicLink(at: mappings.appendingPathComponent("z:"), withDestinationURL: URL(fileURLWithPath: "/"))
        _ = try runner.perform(.play)
        try checkProfiles(local, runner.runtime)
        let logs = try fm.contentsOfDirectory(atPath: local.logs.path)
        try require(logs.filter { $0.hasSuffix(".dxmt") }.count == 1, "per-launch renderer directory")
        print("Process and exit handling passed with a native test double")
        try fm.removeItem(at: fex.appendingPathComponent("xtajit.dll"))
        try reject("missing 32-bit translator") { _ = try Runtime(folder) }
    }

    static func checkReleases() throws {
        let hash = Release.archiveDigest
        func asset(_ name: String, _ digest: String? = nil, _ host: String = "github.com") -> Release.Asset {
            let path = "https://\(host)/\(Release.repo)/releases/download/\(Release.tag)/\(name)"
            return .init(name: name, digest: digest, browser_download_url: URL(string: path)!, size: 1000)
        }
        let file = asset("FineWine-beta.zip", hash)
        let valid = Release(tag_name: Release.tag, assets: [file, asset("finewine-patcher-beta.zip", hash)])
        try require(try valid.standalone().name == file.name, "standalone selected")
        for files in [[file, file], [asset(file.name)], [asset(file.name, hash, "example.org")],
                      [asset(file.name, "sha256:" + String(repeating: "a", count: 64))],
                      [asset("FineWine-patcher-123.zip", hash)]] {
            try reject("unsafe download") { _ = try Release(tag_name: Release.tag, assets: files).standalone() }
        }
    }

    static func checkFrames() throws {
        let frames = try Frames(log: "metal-HUD: 1,230,114,10,5,20,5,75,3\nmetal-HUD: bad\n")
        try require(frames.intervals.count == 3 && frames.p99 == 75 && frames.medianFPS == 50, "timings")
        try reject("no intervals") { _ = try Frames(log: "metal-HUD: 0,0,0,nan,2") }
    }
}
