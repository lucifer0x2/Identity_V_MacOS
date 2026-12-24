import Foundation

// A test app stands next to the installed one. It has its own runtime, its own copy of the game, its own names and caches,
// and a sandbox around Wine that keeps it out of the installed profile. Its build writes the copy's place into Info.plist.
struct TestProfile {
    static let identifier = "local.identityv.launcher.test"
    static let placeKey = "IdentityVTestProfile"
    static let noteKey = "IdentityVTestNote"
    static let name = "Identity V Test"
    let root: URL
    let rules: URL
    let note: String?

    init(root: URL, application: URL, note: String? = nil) {
        self.root = root
        self.note = note
        rules = application.appendingPathComponent("Contents/Resources/test-profile.sb")
    }

    // A test app without a usable place ends here. It must never fall back to another profile or start Wine without its sandbox.
    static func of(_ bundle: Bundle) -> TestProfile? {
        guard bundle.bundleIdentifier == identifier else { return nil }
        do {
            let root = try place(bundle.object(forInfoDictionaryKey: placeKey), installed: Local.installedProfile)
            return TestProfile(root: root, application: bundle.bundleURL, note: bundle.object(forInfoDictionaryKey: noteKey) as? String)
        } catch {
            FileHandle.standardError.write(Data("Error: \(error.localizedDescription)\n".utf8))
            exit(1)
        }
    }

    static func place(_ value: Any?, installed: URL) throws -> URL {
        guard let path = value as? String, path.hasPrefix("/") else {
            throw Problem("This test app does not say where its copy of the game is. Build it again.")
        }
        let root = URL(fileURLWithPath: path)
        func real(_ url: URL) -> String { url.resolvingSymlinksInPath().standardizedFileURL.path.lowercased() + "/" }
        guard !real(root).hasPrefix(real(installed)), !real(installed).hasPrefix(real(root)) else {
            throw Problem("A test app cannot use the installed profile.")
        }
        return root
    }

    func isolate(_ env: inout [String: String]) {
        env["HOME"] = root.appendingPathComponent("home").path
        env["TMPDIR"] = root.appendingPathComponent("tmp").path + "/"
        env["FINEWINE_APP_EXE"] = "dwrg.exe"
        env["FINEWINE_APP_NAME"] = Self.name
        env["DXMT_USE_DEFAULT_METAL_CACHE"] = "1"
        env["DXMT_SHADER_CACHE_PATH"] = root.appendingPathComponent("cache").path
        env["DXMT_IDV_SCENE_LOG"] = "v1"
    }

    // Foundation drops /private from a resolved path. The sandbox compares the real one.
    private static func userCache() throws -> String {
        var name = [CChar](repeating: 0, count: Int(PATH_MAX))
        guard confstr(_CS_DARWIN_USER_CACHE_DIR, &name, name.count) > 0, let real = realpath(name, nil) else {
            throw Problem("Cannot find the user's cache folder.")
        }
        defer { free(real) }
        return String(cString: real)
    }

    func command(_ program: URL, _ arguments: [String]) throws -> (URL, [String]) {
        guard FileManager.default.fileExists(atPath: rules.path) else { throw Problem("Missing the test app's sandbox rules.") }
        return (URL(fileURLWithPath: "/usr/bin/sandbox-exec"),
                ["-D", "USERHOME=" + FileManager.default.homeDirectoryForCurrentUser.path,
                 "-D", "CACHE=" + (try Self.userCache()), "-f", rules.path, program.path] + arguments)
    }

    // Two running copies of the game disturb each other's account and speed.
    static func checkAlone(_ commands: String) throws {
        guard !commands.split(separator: "\n").contains(where: { $0.lowercased().contains("dwrg.exe") }) else {
            throw Problem("Identity V already runs. Close that window first, then press Play again.")
        }
    }

    func checkAlone() throws {
        let list = Process(), output = Pipe()
        list.executableURL = URL(fileURLWithPath: "/bin/ps")
        list.arguments = ["-axo", "command="]
        list.standardOutput = output
        try list.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        list.waitUntilExit()
        guard list.terminationReason == .exit, list.terminationStatus == 0, !data.isEmpty else {
            throw Problem("Cannot tell whether Identity V already runs.")
        }
        try Self.checkAlone(String(decoding: data, as: UTF8.self))
    }
}
