import Foundation

// Pass the official browser redirect to the same Windows handler named by
// the original installer. Never include the URL in wrapper messages or logs.
struct LoginLink {
    private let link: URL
    private let received = Date()

    init?(_ url: URL) {
        guard url.absoluteString.utf8.count <= 8192,
              let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme?.lowercased() == "loadingbay",
              parts.percentEncodedHost?.lowercased() == "mygame",
              parts.user == nil, parts.password == nil, parts.port == nil,
              ["", "/"].contains(parts.path), parts.fragment == nil,
              let items = parts.queryItems, items.count == 2,
              Set(items.map(\.name)) == ["code", "state"] else { return nil }
        for item in items {
            guard let value = item.value, !value.isEmpty,
                  value.utf8.allSatisfy({ (33...126).contains($0) }),
                  value.rangeOfCharacter(from: CharacterSet(charactersIn: "\"'\\&;#%")) == nil
            else { return nil }
        }
        link = url
    }

    func forward(root: URL) throws {
        guard Date().timeIntervalSince(received) < 120 else {
            throw Problem("This request expired. Start login again in Loading Bay.")
        }
        let local = Local(root: root, loadingBay: true)
        try local.prepare()
        let launcher = try local.game()
        guard try Local.digest(launcher) == "2854c6bc24fbe99223614ba633300d5b3cd1e9a8038ab60e9ec63331bb85412d" else {
            throw Problem("The original Loading Bay launcher is required for browser login.")
        }
        let runtime = try Runtime(local.runtime)
        let runner = Runner(local: local, runtime: runtime, hud: false, sync: true)
        _ = try runner.perform(.check)
        let task = Process()
        task.executableURL = runtime.loader
        task.currentDirectoryURL = launcher.deletingLastPathComponent()
        task.arguments = [launcher.path, link.absoluteString]
        task.environment = runtime.environment(local, hud: false, sync: true)
        task.standardInput = FileHandle.nullDevice
        task.standardOutput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        try task.run()
        task.waitUntilExit()
        guard task.terminationReason == .exit, task.terminationStatus == 0 else {
            throw Problem("Loading Bay could not receive the link.")
        }
    }
}
