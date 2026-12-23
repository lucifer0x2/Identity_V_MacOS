import Foundation

@main
struct GameDownloadTests {
    static let fm = FileManager.default

    static func main() async throws {
        let root = fm.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: root) }
        let local = Local(root: root, loadingBay: true, application: root.appendingPathComponent("IdentityV.app"))
        try local.prepare()
        try fm.createDirectory(at: local.drive, withIntermediateDirectories: true)
        let mapping = local.prefix.appendingPathComponent("dosdevices/c:")
        try fm.createDirectory(at: mapping.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fm.createSymbolicLink(at: mapping, withDestinationURL: local.drive)
        let task = GameDownload(local: local)
        if CommandLine.arguments.contains("--network") {
            try await smoke(task)
            return
        }

        let url = URL(string: "https://h55na-h.gdl.easebar.com/test")!
        let entry = GameDistribution.Entry(path: "dwrg.exe", size: 3, md5: "900150983cd24fb0d6963f7d28e17f72", url: url)
        let package = GameDistribution(files: [entry], directories: [], size: 3)
        do {
            _ = try GameDistribution.verified(Data(#"{"data":{"main_content":{"startup_path":"dwrg.exe"}}}"#.utf8))
            fatalError("Accepted changed manifest")
        } catch {}
        for path in ["../bad", "/outside", "a\\b", "x:/bad"] {
            let bad = GameDistribution(files: [entry], directories: [.init(path: path)], size: 3)
            do { try bad.validate(); fatalError("Accepted unsafe path") } catch {}
        }
        let mock: GameDownload.Fetch = { _, _ in Data("abc".utf8) }
        func reject(_ fetch: @escaping GameDownload.Fetch, _ reason: String) async throws {
            do {
                try await task.install(package, fetch: fetch) { _ in }
                fatalError("Installed an untrusted game")
            } catch {
                guard error.localizedDescription.contains(reason) else { throw error }
            }
        }
        try await reject({ _, _ in Data("xyz".utf8) }, "Checksum mismatch")
        let staged = task.stage.appendingPathComponent("dwrg.exe")
        try Data("a".utf8).write(to: staged)
        try await reject({ _, range in
            precondition(range == 1..<3)
            return Data("bc".utf8)
        }, "Invalid DOS header")
        let restored = try Data(contentsOf: staged)
        precondition(restored == Data("abc".utf8) && !local.hasClient)
        let stray = task.stage.appendingPathComponent("unexpected")
        try Data().write(to: stray)
        try await reject(mock, "Unexpected file")
        try fm.removeItem(at: stray)
        let saved = root.appendingPathComponent("saved")
        try fm.moveItem(at: staged, to: saved)
        try fm.createSymbolicLink(at: staged, withDestinationURL: saved)
        try await reject(mock, "Unexpected file")
        try fm.removeItem(at: staged)
        try fm.linkItem(at: saved, to: staged)
        try await reject(mock, "Unexpected file")
        try fm.removeItem(at: staged)
        try await reject({ _, _ in Data([1]) }, "Incomplete response")
        let lock = open(local.profile.path, O_RDONLY | O_DIRECTORY)
        precondition(lock >= 0 && flock(lock, LOCK_EX | LOCK_NB) == 0)
        try await reject(mock, "Another download")
        close(lock)
        try fm.createDirectory(at: local.clientPath.deletingLastPathComponent(), withIntermediateDirectories: false)
        try await reject(mock, "Existing games")
        print("Manifest, resume, corrupt data, link protection, locking and existing game checks passed.")
    }

    // Opt-in network test. No game execution. Publish only in the disposable profile.
    static func smoke(_ task: GameDownload) async throws {
        let service = GameTransfer()
        let package = try await service.manifest()
        precondition(package.size == 17_602_266_736 && package.files.count == 444)
        let entry = package.files.first { $0.path == "dwrg.exe" }!
        try fm.createDirectory(at: task.stage, withIntermediateDirectories: false)
        let partial = try await service.chunk(entry, 0..<1024)
        try partial.write(to: task.stage.appendingPathComponent(entry.path))
        let sample = GameDistribution(files: [entry], directories: package.directories, size: entry.size)
        try await task.install(sample, fetch: { file, range in
            precondition(range.lowerBound == 1024)
            return try await service.chunk(file, range)
        }) { _ in }
        _ = try task.local.client()
        precondition(!fm.fileExists(atPath: task.stage.path))
        print("Official 444-file manifest, CDN range resume, MD5, AMD64, SHA-256 and exclusive publication passed.")
    }
}
