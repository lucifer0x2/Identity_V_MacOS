import Foundation
import CryptoKit

struct Problem: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

struct Local {
    let root: URL
    let loadingBay: Bool
    let application: URL?
    let test: TestProfile?

    init(root: URL, loadingBay: Bool = false, application: URL? = nil, test: TestProfile? = nil) {
        self.root = root
        self.loadingBay = loadingBay
        self.application = application
        self.test = test
    }

    static let supportName = "com.netease.idv.finewine"
    static func active(loadingBay: Bool) -> Local {
        let app = Bundle.main.bundleURL
        if let test = TestProfile.of(.main) {
            return Local(root: test.root, loadingBay: loadingBay, application: app, test: test)
        }
        // Diagnostic copies have unique bundle identifiers and isolated prefixes.
        guard Bundle.main.bundleIdentifier == "local.identityv.launcher" else {
            return Local(root: app.deletingLastPathComponent(), loadingBay: loadingBay)
        }
        return Local(root: installedProfile, loadingBay: loadingBay, application: app)
    }
    static var installedProfile: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent(supportName)
    }

    var state: URL { application == nil ? root.appendingPathComponent(".identityv") : root }
    var profile: URL { loadingBay && test == nil ? state.appendingPathComponent("loadingbay") : state }
    var prefix: URL { profile.appendingPathComponent("prefix") }
    var installer: URL { root.appendingPathComponent("Identity_V_setup.exe") }
    var standaloneInstaller: URL {
        state.appendingPathComponent("installers/identityv_setup_neox2_oversea_release_240912.exe")
    }
    var resources: URL {
        (application ?? root.appendingPathComponent("IdentityV.app")).appendingPathComponent("Contents/Resources")
    }
    var runtime: URL {
        if application != nil { return resources.appendingPathComponent("Runtime") }
        return state.appendingPathComponent("FineWine.app/Contents/Resources/Runtime")
    }
    var gameRuntime: URL? {
        if application != nil { return runtime }
        // Trials have their own explicit runtime and no installed FineWine bundle.
        return FileManager.default.fileExists(atPath: state.appendingPathComponent("FineWine.app").path) ? runtime : nil
    }

    func selectedRuntime(_ saved: String?) -> URL {
        if let gameRuntime { return gameRuntime }
        if let saved, !saved.isEmpty { return URL(fileURLWithPath: saved) }
        return runtime
    }
    var logs: URL { profile.appendingPathComponent("logs") }
    var gameConfig: URL { profile.appendingPathComponent("game.txt") }
    var drive: URL { prefix.appendingPathComponent("drive_c") }

    static let current = active(loadingBay: false)
    var hasClient: Bool { loadingBay && FileManager.default.fileExists(atPath: clientPath.path) }
    static let installerDigest = "508c96dd4320a40da830d3f75fca5c95eacf60e05e74794738c0f57c23bd368a"
    // Microsoft winget-pkgs, NetEase.IdentityV 2.0.0.1, international x86 installer.
    static let standaloneDigest = "f25ab7e8cc61c4626a6d67d65dee68f147d2e12f8c804a08e46d1bb5b357635a"

    func prepare() throws {
        let paths = loadingBay ? [state, profile, prefix, logs] : [state, prefix, logs]
        for path in paths {
            guard path.resolvingSymlinksInPath().standardizedFileURL.path == path.standardizedFileURL.path
                else { throw Problem("Use a dedicated local directory without symlinks.") }
            try FileManager.default.createDirectory(at: path, withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
        }
        if loadingBay {
            let mapping = prefix.appendingPathComponent("dosdevices/c:")
            let mapped = (try? FileManager.default.destinationOfSymbolicLink(atPath: mapping.path)) != nil
            guard drive.resolvingSymlinksInPath().path == drive.path,
                  !mapped || mapping.resolvingSymlinksInPath().path == drive.path else {
                throw Problem("The LoadingBay C: drive must stay inside its own prefix.")
            }
        }
    }

    // FineWine's default Z: maps to /. Never create or change a drive mapping.
    func rendererLogPath(for log: URL) throws -> String? {
        let mapping = prefix.appendingPathComponent("dosdevices/z:")
        guard mapping.resolvingSymlinksInPath().path == "/",
              log.deletingLastPathComponent().path == logs.path,
              !logs.path.contains("\\"), !logs.path.contains(":") else { return nil }
        let folder = log.deletingPathExtension().appendingPathExtension("dxmt")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false,
                                                attributes: [.posixPermissions: 0o700])
        return "Z:" + folder.path.replacingOccurrences(of: "/", with: "\\")
    }

    static func digest(_ url: URL) throws -> String {
        let stream = try FileHandle(forReadingFrom: url)
        defer { try? stream.close() }
        var hash = SHA256()
        while let bytes = try stream.read(upToCount: 1024 * 1024), !bytes.isEmpty {
            hash.update(data: bytes)
        }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }

    func verifyInstaller(standalone: Bool = false) throws {
        let source = standalone ? standaloneInstaller : installer
        let expected = standalone ? Self.standaloneDigest : Self.installerDigest
        guard source.resolvingSymlinksInPath().path == source.path,
              try Self.machine(source) == 0x14c, try Self.digest(source) == expected else {
            throw Problem("Installer validation failed for \(source.lastPathComponent). Check its source.")
        }
    }

    static func machine(_ url: URL) throws -> UInt16 {
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let head = try file.read(upToCount: 64) ?? Data()
        guard head.count == 64, head.starts(with: [77, 90]) else { throw Problem("Invalid DOS header.") }
        let offset = head.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: 60, as: UInt32.self) }
        try file.seek(toOffset: UInt64(offset))
        let pe = try file.read(upToCount: 6) ?? Data()
        guard pe.count == 6, pe.starts(with: [80, 69, 0, 0]) else { throw Problem("Invalid PE header.") }
        return UInt16(pe[4]) | UInt16(pe[5]) << 8
    }

    func checkGame(_ url: URL) throws -> URL {
        let file = url.resolvingSymlinksInPath().standardizedFileURL
        guard file.path.hasPrefix(drive.resolvingSymlinksInPath().path + "/"),
              file.pathExtension.lowercased() == "exe",
              [UInt16(0x14c), 0x8664, 0xaa64].contains(try Self.machine(file))
            else { throw Problem("Choose the installed Windows launcher inside this prefix's C: drive.") }
        return file
    }

    func saveGame(_ url: URL) throws {
        let game = try checkGame(url)
        try String(game.path.dropFirst(drive.resolvingSymlinksInPath().path.count + 1))
            .write(to: gameConfig, atomically: true, encoding: .utf8)
    }

    // The official package's startup_path in our independent APFS working copy.
    // Leave the preserved distribution and the launcher's game.txt untouched.
    var clientPath: URL { drive.appendingPathComponent("IDV-Check/dwrg.exe") }

    func client() throws -> URL {
        let path = clientPath
        guard loadingBay, prefix.appendingPathComponent("dosdevices/c:").resolvingSymlinksInPath().path == drive.path,
              path.resolvingSymlinksInPath().path == path.path,
              FileManager.default.fileExists(atPath: path.path) else {
            throw Problem("Missing the separate Identity V client or its Loading Bay C: drive.")
        }
        try Self.verifyClient(path)
        return path
    }

    static func verifyClient(_ path: URL) throws {
        guard path.resolvingSymlinksInPath().path == path.path,
              try Self.machine(path) == 0x8664,
              try Self.digest(path) == "1d20cd83826f5246add41992d517cc390cace83ecc0528faa222d12e9b51c45e" else {
            throw Problem("The client executable changed. Verify the official update before launching.")
        }
    }

    func game() throws -> URL {
        let relative = try String(contentsOf: gameConfig, encoding: .utf8)
        let target = drive.appendingPathComponent(relative)
        let game = try checkGame(target)
        if loadingBay {
            guard relative == "LoadingBay/LoadingBayLauncher.exe", game.path == target.path,
                  try Self.machine(game) == 0x8664 else {
                throw Problem("Invalid LoadingBay launcher selection.")
            }
        }
        return game
    }
}
