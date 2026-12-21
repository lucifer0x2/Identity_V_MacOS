import Foundation

extension Local {
    // Import only the Windows game. Wine creates the new user's registry and drive mappings.
    func importGame(from source: URL) throws {
        try prepare()
        let fm = FileManager.default
        let folder = source.standardizedFileURL
        let destination = clientPath.deletingLastPathComponent()
        guard application != nil, loadingBay, folder.resolvingSymlinksInPath().path == folder.path,
              !drive.path.hasPrefix(folder.path + "/"), folder.path != drive.path,
              prefix.appendingPathComponent("dosdevices/c:").resolvingSymlinksInPath().path == drive.path,
              !fm.fileExists(atPath: destination.path) else {
            throw Problem("Choose a separate game folder. Existing installations cannot be overwritten.")
        }
        try Self.verifyClient(folder.appendingPathComponent("dwrg.exe"))
        let staging = drive.appendingPathComponent(".import-" + UUID().uuidString)
        defer { try? fm.removeItem(at: staging) }
        try fm.copyItem(at: folder, to: staging)
        try Self.verifyClient(staging.appendingPathComponent("dwrg.exe"))
        var scanError: Error?
        guard let entries = fm.enumerator(at: staging, includingPropertiesForKeys: [.isSymbolicLinkKey],
                                          errorHandler: { _, error in scanError = error; return false }) else {
            throw Problem("Unable to inspect the copied game.")
        }
        for case let file as URL in entries {
            if try file.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink == true {
                throw Problem("The game folder contains a symbolic link. Choose an independent copy.")
            }
        }
        if let scanError { throw scanError }
        try fm.moveItem(at: staging, to: destination)
    }
}
