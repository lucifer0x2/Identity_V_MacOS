import Foundation

struct Release: Decodable {
    let tag_name: String
    let assets: [Asset]
    struct Asset: Decodable {
        let name: String
        let digest: String?
        let browser_download_url: URL
        let size: Int
    }
    static let tag = "nightly_26.3.0.20261219_79610e8804d4e29feabb5f0e8041687a3e146a32"
    static let repo = "stoicswe/FineWine"
    static let archiveDigest = "sha256:925307127879d02ca3c6a0a41c540ed1cbb2f7c68f41bba1cda312eadcd30947"
    static let api = URL(string: "https://api.github.com/repos/\(repo)/releases/tags/\(tag)")!

    func standalone() throws -> Asset {
        let files = assets.filter { $0.name.hasPrefix("FineWine-") && $0.name.hasSuffix(".zip")
            && !$0.name.lowercased().contains("patcher") }
        guard tag_name == Self.tag, files.count == 1, let file = files.first,
              file.size > 0, file.size < 2_000_000_000,
              file.name.range(of: #"^FineWine-[a-zA-Z0-9_.+-]+\.zip$"#, options: .regularExpression) != nil,
              file.browser_download_url.absoluteString ==
                "https://github.com/\(Self.repo)/releases/download/\(Self.tag)/\(file.name)",
              file.digest == Self.archiveDigest else {
            throw Problem("No unique standalone FineWine ZIP with a SHA-256 digest in this release.")
        }
        return file
    }

    static func acquire(_ local: Local) async throws {
        try local.prepare()
        let fm = FileManager.default
        let target = local.state.appendingPathComponent("FineWine.app")
        guard !fm.fileExists(atPath: target.path) else {
            throw Problem("A local runtime already exists. Choose another runtime to switch.")
        }
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        var request = URLRequest(url: api)
        request.setValue("IdentityV-Mac/0.1", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw Problem("Cannot read the pinned GitHub release. Select a local runtime instead.")
        }
        let file = try JSONDecoder().decode(Self.self, from: data).standalone()
        let (archive, reply) = try await session.download(from: file.browser_download_url)
        defer { try? fm.removeItem(at: archive) }
        guard (reply as? HTTPURLResponse)?.statusCode == 200,
              reply.url?.scheme == "https",
              try archive.resourceValues(forKeys: [.fileSizeKey]).fileSize == file.size,
              try "sha256:" + Local.digest(archive) == file.digest else {
            throw Problem("Runtime integrity check failed. No runtime was installed.")
        }
        let staging = local.state.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: staging, withIntermediateDirectories: false)
        defer { try? fm.removeItem(at: staging) }
        let unpack = Process()
        unpack.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        unpack.arguments = ["-x", "-k", archive.path, staging.path]
        try unpack.run()
        unpack.waitUntilExit()
        let app = staging.appendingPathComponent("FineWine.app")
        guard unpack.terminationStatus == 0,
              app.resolvingSymlinksInPath().path == app.path,
              Runtime.locate(in: app).resolvingSymlinksInPath().path.hasPrefix(app.path + "/") else {
            throw Problem("Unexpected layout in FineWine ZIP.")
        }
        _ = try Runtime(app)
        try fm.moveItem(at: app, to: target)
    }
}
