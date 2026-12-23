import Foundation
import CryptoKit

struct GameDownload {
    typealias Fetch = @Sendable (GameDistribution.Entry, Range<Int64>) async throws -> Data
    let local: Local
    var stage: URL { local.profile.appendingPathComponent("direct-40-1278") }
    private var target: URL { local.clientPath.deletingLastPathComponent() }
    private let fm = FileManager.default

    func install(_ package: GameDistribution, fetch: @escaping Fetch,
                 progress: @escaping @Sendable (Int64) async -> Void) async throws {
        try package.validate()
        try local.prepare()
        let lock = open(local.profile.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard lock >= 0 else { throw Problem("Cannot open the game profile.") }
        defer { close(lock) }
        guard flock(lock, LOCK_EX | LOCK_NB) == 0 else { throw Problem("Another download is running.") }
        try checkDestination()
        try createFolder(stage)
        for directory in package.directories { try createFolder(stage.appendingPathComponent(directory.path)) }
        let received = try inventory(package)
        let free = try fm.attributesOfFileSystem(forPath: stage.path)[.systemFreeSize] as? NSNumber
        let required = package.size - received + 6 * 1_073_741_824
        guard let free, free.int64Value >= required else {
            throw Problem(String(format: "Free at least %.2f GiB to continue.", Double(required) / 1_073_741_824))
        }
        let meter = DownloadMeter(bytes: received, notify: progress)
        await meter.add(0)
        try await withThrowingTaskGroup(of: Void.self) { group in
            for (index, entry) in package.files.enumerated() {
                if index >= 6 { try await group.next() }
                try Task.checkCancellation()
                group.addTask { try await transfer(entry, fetch: fetch, meter: meter) }
            }
            try await group.waitForAll()
        }
        try Task.checkCancellation()
        guard try inventory(package) == package.size else { throw Problem("Incomplete game download.") }
        try Local.verifyClient(stage.appendingPathComponent("dwrg.exe"))
        try checkDestination()
        try Task.checkCancellation()
        guard renamex_np(stage.path, target.path, UInt32(RENAME_EXCL)) == 0 else {
            throw Problem("Cannot install the verified game. Check the destination and retry.")
        }
    }

    private func checkDestination() throws {
        var info = stat()
        guard local.application != nil, local.loadingBay,
              local.drive.resolvingSymlinksInPath().path == local.drive.path,
              local.prefix.appendingPathComponent("dosdevices/c:").resolvingSymlinksInPath().path == local.drive.path,
              lstat(target.path, &info) != 0, errno == ENOENT else {
            throw Problem("A private C: drive and an unused IDV-Check folder are required. Existing games are preserved.")
        }
    }

    private func createFolder(_ path: URL) throws {
        var info = stat()
        if mkdir(path.path, 0o700) != 0 {
            guard errno == EEXIST, lstat(path.path, &info) == 0, info.st_mode & S_IFMT == S_IFDIR,
                  info.st_uid == geteuid(), path.resolvingSymlinksInPath().path == path.path else {
                throw Problem("Unexpected download directory.")
            }
        }
    }

    private func inventory(_ package: GameDistribution) throws -> Int64 {
        let expected = Dictionary(uniqueKeysWithValues: package.files.map { ($0.path, $0.size) })
        let folders = Set(package.directories.map(\.path))
        var bytes: Int64 = 0
        for folder in [""] + folders.sorted() {
            let base = folder.isEmpty ? stage : stage.appendingPathComponent(folder)
            for name in try fm.contentsOfDirectory(atPath: base.path) {
                let relative = folder.isEmpty ? name : folder + "/" + name
                var info = stat()
                guard lstat(base.appendingPathComponent(name).path, &info) == 0, info.st_uid == geteuid() else {
                    throw Problem("Cannot inspect staged game files.")
                }
                if info.st_mode & S_IFMT == S_IFDIR, folders.contains(relative) { continue }
                guard let size = expected[relative], info.st_mode & S_IFMT == S_IFREG,
                      info.st_nlink == 1, info.st_size <= size else {
                    throw Problem("Unexpected file in the download directory. Installation stopped.")
                }
                bytes += info.st_size
            }
        }
        return bytes
    }

    private func transfer(_ entry: GameDistribution.Entry, fetch: Fetch, meter: DownloadMeter) async throws {
        let path = stage.appendingPathComponent(entry.path)
        let fd = open(path.path, O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK, 0o600)
        guard fd >= 0 else { throw Problem("Cannot open \(entry.path).") }
        let file = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        defer { try? file.close() }
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_nlink == 1, info.st_mode & S_IFMT == S_IFREG,
              info.st_uid == geteuid(), info.st_size <= entry.size else { throw Problem("Unsafe staging file.") }
        var offset = Int64(try file.seekToEnd())
        for attempt in 0...1 {
            while offset < entry.size {
                try Task.checkCancellation()
                let range = offset..<min(offset + 4 * 1_048_576, entry.size)
                let bytes = try await fetch(entry, range)
                try Task.checkCancellation()
                guard bytes.count == range.count else { throw Problem("Incomplete response for \(entry.path).") }
                try file.write(contentsOf: bytes)
                offset = range.upperBound
                await meter.add(Int64(bytes.count))
            }
            try file.seek(toOffset: 0)
            var hash = Insecure.MD5()
            while let data = try file.read(upToCount: 1_048_576), !data.isEmpty {
                try Task.checkCancellation()
                hash.update(data: data)
            }
            if hash.finalize().map({ String(format: "%02x", $0) }).joined() == entry.md5 { return }
            guard attempt == 0 else { throw Problem("Checksum mismatch for \(entry.path). Retry to resume.") }
            try file.truncate(atOffset: 0)
            try file.seek(toOffset: 0)
            await meter.add(-offset)
            offset = 0
        }
    }
}

private actor DownloadMeter {
    var bytes: Int64
    let notify: @Sendable (Int64) async -> Void

    init(bytes: Int64, notify: @escaping @Sendable (Int64) async -> Void) {
        self.bytes = bytes
        self.notify = notify
    }

    func add(_ amount: Int64) async {
        bytes += amount
        await notify(bytes)
    }
}
