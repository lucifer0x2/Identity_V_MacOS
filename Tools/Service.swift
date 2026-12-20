import Foundation

// Mirror the supplied installer's Common Files copy and service registration
// in the isolated Windows prefix only. Never overwrite or replace a service.
@main
struct Service {
    static func main() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).resolvingSymlinksInPath()
        let local = Local(root: root, loadingBay: true)
        try local.prepare()
        try local.verifyInstaller()
        let runtime = try Runtime(local.runtime)
        try runtime.verifySignatures()
        let launcher = try local.game()
        let name = "LoadingBayService"
        let source = launcher.deletingLastPathComponent()
            .appendingPathComponent("1.5.26.11/LoadingBayService.exe")
        let relative = "Program Files/Common Files/LoadingBay/LoadingBayService.exe"
        let target = local.drive.appendingPathComponent(relative)
        let digest = "a1295c489957a14179ecf14ad5d27e6c3de275253ae9741d2159c203723b8cf4"
        guard source.resolvingSymlinksInPath().path == source.path,
              target.resolvingSymlinksInPath().path == target.path,
              try Local.digest(source) == digest, try Local.machine(source) == 0x8664 else {
            throw Problem("Expected the original service inside the Loading Bay prefix.")
        }

        func control(_ action: String, _ args: [String] = []) throws -> Int32 {
            let task = Process()
            task.executableURL = runtime.loader
            task.currentDirectoryURL = local.drive
            task.environment = runtime.environment(local, hud: false, sync: true)
            task.arguments = [#"C:\windows\system32\sc.exe"#, action, name] + args
            try task.run()
            task.waitUntilExit()
            print("sc \(action) exit \(task.terminationStatus)")
            return task.terminationStatus
        }

        if CommandLine.arguments.dropFirst() == ["--query"] {
            exit(try control("query"))
        }
        guard CommandLine.arguments.count == 1 else { throw Problem("Expected --query or no arguments.") }
        let fm = FileManager.default
        guard !fm.fileExists(atPath: target.path) else { throw Problem("Existing service file.") }
        try fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fm.copyItem(at: source, to: target)
        let bin = "\"C:\\" + relative.replacingOccurrences(of: "/", with: "\\") + "\""
        guard try Local.digest(target) == digest,
              try control("create", ["start=", "auto", "binPath=", bin]) == 0,
              try control("start") == 0 else { exit(1) }
        exit(try control("query"))
    }
}
