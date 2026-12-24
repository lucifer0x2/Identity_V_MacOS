import Foundation

struct Runtime {
    let root: URL
    let loader: URL
    let server: URL
    let dxmt: URL
    let nativeControl: Bool
    let nativeComparison: Bool
    let nativeSSAO: Bool
    let nativeGraphics: Bool
    let nativeDetail: Bool
    let shadowSelection: Bool
    let sceneEffects: Bool
    let runtimeID: String
    static let graphicsID = "finewine-12.0-rc1-idv-9548c1c9b04b-graphics-detail-v2"
    let defaults: [String: String]
    static let forkLock = "9548c1c9b04bf1df363496ee1145bc27d6f57be870905da3eae80a24ce8f0713"
    static let forkID = "finewine-12.0-rc1-idv-9548c1c9b04b-super-v2"
    let installedFork: Bool

    static func locate(in selected: URL) -> URL {
        selected.pathExtension == "app" ? selected.appendingPathComponent("Contents/Resources/Runtime") : selected
    }

    init(_ location: URL) throws {
        let folder = Self.locate(in: location).resolvingSymlinksInPath()
        let fm = FileManager.default
        let manifest = folder.appendingPathComponent("runtime.json")
        guard fm.fileExists(atPath: manifest.path) else {
            throw Problem("Choose standalone FineWine.app or its Runtime directory with runtime.json.")
        }
        let data = try Data(contentsOf: manifest)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw Problem("Invalid runtime manifest.")
        }
        root = folder
        let bin = folder.appendingPathComponent("bin")
        func executable(_ key: String, _ names: [String]) throws -> URL {
            var options = names.map { bin.appendingPathComponent($0) }
            if let path = json[key] as? String {
                options.insert(folder.appendingPathComponent(path), at: 0)
            }
            guard let path = options.first(where: { fm.isExecutableFile(atPath: $0.path) })?
                .resolvingSymlinksInPath(), path.path.hasPrefix(folder.path + "/") else {
                throw Problem("Missing native Wine \(key) in this runtime.")
            }
            try Self.checkArm64(path)
            return path
        }
        loader = try executable("loader", ["wine", "wine64"])
        server = try executable("server", ["wineserver", "wineserver-arm64", "wineserver64"])
        for name in ["wine-preloader", "wine64-preloader", "wine", "wine64"] {
            let helper = bin.appendingPathComponent(name)
            if fm.isExecutableFile(atPath: helper.path) { try Self.checkArm64(helper) }
        }
        defaults = (json["environment"] ?? json["env"]) as? [String: String] ?? [:]
        guard (json["architecture"] as? String ?? "arm64") == "arm64",
              let graphics = json["graphics"] as? [String: [String: Any]],
              let path = graphics["dxmt"]?["dllPath"] as? String,
              !path.isEmpty, !path.hasPrefix("/"), !path.contains(":"),
              !path.split(separator: "/").contains("..") else {
            throw Problem("Expected an ARM64 FineWine manifest with a relative DXMT path.")
        }
        dxmt = folder.appendingPathComponent(path).resolvingSymlinksInPath()
        nativeControl = graphics["dxmt"]?["nativeControl"] as? String == "v1"
        nativeComparison = nativeControl && graphics["dxmt"]?["nativeComparison"] as? String == "v2"
        nativeSSAO = nativeComparison && defaults["DXMT_IDV_DEPTH"] == "flow"
            && graphics["dxmt"]?["nativeSSAO"] as? String == "v1"
        nativeGraphics = nativeSSAO && graphics["dxmt"]?["nativeGraphics"] as? String == "v1"
        nativeDetail = nativeGraphics && graphics["dxmt"]?["nativeDetail"] as? String == "v1"
        shadowSelection = nativeDetail && graphics["dxmt"]?["shadowSelection"] as? String == "v1"
        sceneEffects = graphics["dxmt"]?["sceneEffects"] as? String == "v1"
        runtimeID = json["id"] as? String ?? ""
        let selected = Self.locate(in: location).standardizedFileURL
        let embedded = selected.path == Local.current.gameRuntime?.path && Local.current.application != nil
        installedFork = embedded || selected.path.hasSuffix("/.identityv/FineWine.app/Contents/Resources/Runtime")
        if installedFork {
            let info = root.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Info.plist")
            let supported = embedded ? shadowSelection && runtimeID == Self.graphicsID :
                nativeComparison && !nativeSSAO && defaults["DXMT_IDV_DEPTH"] == nil && runtimeID == Self.forkID
            guard selected.path == root.path, supported, json["sourceLockSHA256"] as? String == Self.forkLock,
                  let metadata = try PropertyListSerialization.propertyList(from: Data(contentsOf: info),
                                                                          format: nil) as? [String: Any],
                  metadata[embedded ? "FineWineBundleIdentifier" : "CFBundleIdentifier"] as? String == "io.github.lucifer0x2.FineWine",
                  metadata["FineWineChannel"] as? String == "local" else {
                throw Problem("The installed game requires the local Identity V FineWine fork with SUPER.")
            }
        }
        func requireModule(_ file: URL) throws {
            let resolved = file.resolvingSymlinksInPath()
            guard resolved.path.hasPrefix(folder.path + "/"),
                  let info = try? resolved.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                  info.isRegularFile == true, (info.fileSize ?? 0) > 0 else {
                throw Problem("Required runtime module missing or outside runtime: \(file.lastPathComponent)")
            }
        }
        for module in ["xtajit.dll", "xtajit64.dll"] {
            try requireModule(folder.appendingPathComponent("lib/wine/aarch64-windows/" + module))
        }
        for arch in ["i386-windows", "aarch64-windows"] {
            for module in ["dxgi.dll", "d3d11.dll"] {
                try requireModule(dxmt.appendingPathComponent(arch + "/" + module))
            }
        }
    }

    func verifySignatures() throws {
        let enclosing = root.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        var binaries = [loader, server]
        if enclosing.pathExtension == "app" && Self.locate(in: enclosing).path == root.path {
            binaries.insert(enclosing, at: 0)
        }
        for binary in binaries {
            let verify = Process()
            verify.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
            verify.arguments = ["--verify", "--strict", binary.path]
            let errors = Pipe()
            verify.standardError = errors
            try verify.run()
            let details = errors.fileHandleForReading.readDataToEndOfFile()
            verify.waitUntilExit()
            guard verify.terminationStatus == 0 else {
                let reason = String(decoding: details.prefix(512), as: UTF8.self)
                throw Problem("Signature check failed for \(binary.lastPathComponent). Wine was not started. \(reason)")
            }
        }
    }

    static func checkArm64(_ path: URL) throws {
        let f = try FileHandle(forReadingFrom: path)
        defer { try? f.close() }
        let data = try f.read(upToCount: 16) ?? Data()
        // Reject Intel slices and script shims before starting any runtime process.
        guard data.count == 16, data.starts(with: [0xcf,0xfa,0xed,0xfe,12,0,0,1]),
              Array(data[12...15]) == [2,0,0,0] else {
            throw Problem("\(path.lastPathComponent) must be an ARM64-only macOS executable.")
        }
    }

    func environment(_ local: Local, hud: Bool, sync: Bool) -> [String: String] {
        var env = ProcessInfo.processInfo.environment.filter {
            ["LANG", "LC_ALL", "HOME", "USER", "LOGNAME", "TMPDIR", "SHELL"].contains($0.key)
        }
        for (key, value) in defaults where key.hasPrefix("FEX_") || key.hasPrefix("DXMT_") {
            env[key] = value.replacingOccurrences(of: "$" + "{root}", with: root.path)
                .replacingOccurrences(of: "$" + "{prefix}", with: local.prefix.path)
        }
        env["PATH"] = root.appendingPathComponent("bin").path + ":/usr/bin:/bin:/usr/sbin:/sbin"
        env["WINEPREFIX"] = local.prefix.path
        env["WINELOADER"] = loader.path
        env["WINESERVER"] = server.path
        env["WINEDLLPATH"] = dxmt.path
        if local.loadingBay { env["FINEWINE_VULKAN_DRIVER"] = "kosmickrisp" }
        env["WINEDLLOVERRIDES"] = "winemenubuilder.exe=d"
        env["FINEWINE_NO_REDIST_STANDIN"] = "1"
        env["WINEDEBUG"] = "fixme-all"
        env["WINEMSYNC"] = sync ? "1" : "0"
        env["DYLD_FALLBACK_LIBRARY_PATH"] = root.appendingPathComponent("lib").path + ":/usr/lib"
        if hud {
            env["FINEWINE_METAL_HUD"] = "1"
            env["MTL_HUD_ENABLED"] = "1"
            env["MTL_HUD_LOG_ENABLED"] = "1"
        }
        local.test?.isolate(&env)
        return env
    }

    // How Wine starts a Windows program for this profile.
    func command(_ local: Local, _ arguments: [String]) throws -> (URL, [String]) {
        try local.test?.command(loader, arguments) ?? (loader, arguments)
    }
}
