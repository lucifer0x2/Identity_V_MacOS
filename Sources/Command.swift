import Foundation

enum Command {
    static func run(_ args: [String]) -> Never {
        let loadingBay = args.first == "--check-loadingbay" || args.first == "--loadingbay" || args.first == "--client"
        let local = Local(root: Local.current.root, loadingBay: loadingBay)
        do {
            switch args.first {
            case "--doctor":
                try Runtime.checkArm64(Bundle.main.executableURL!)
                print("ARM64 launcher")
                try local.verifyInstaller()
                print("Original PE32 installer SHA-256 matched")
                if FileManager.default.fileExists(atPath: local.standaloneInstaller.path) {
                    try local.verifyInstaller(standalone: true)
                    print("Standalone PE32 installer SHA-256 matched WinGet 2.0.0.1")
                }
                for name in ["386", "amd64"] {
                    let path = local.resources.appendingPathComponent("check-\(name).exe")
                    let type = try Local.machine(path)
                    guard type == (name == "386" ? 0x14c : 0x8664) else { throw Problem("Wrong probe architecture.") }
                    print("Windows \(name) probe present")
                }
                _ = try Runtime(selected(local, args))
                print("Runtime layout passed. Use --check for execution.")
            case "--check", "--install-standalone", "--play", "--check-loadingbay", "--loadingbay", "--client":
                guard args.count <= 2 else { throw Problem("Expected at most one runtime path.") }
                let runtime = try Runtime(selected(local, args))
                let action: Runner.Action
                switch args.first {
                case "--play", "--loadingbay": action = .play
                case "--client": action = .client
                case "--install-standalone": action = .standalone
                default: action = .check
                }
                let prefs = UserDefaults.standard
                let runner = Runner(local: local, runtime: runtime,
                                    hud: (action == .play || action == .client) && prefs.bool(forKey: "hud"),
                                    sync: action == .check || (prefs.object(forKey: "sync") as? Bool ?? true))
                print(try runner.perform(action))
            case "--download":
                Task.detached {
                    do { try await Release.acquire(local); print("Runtime downloaded"); exit(0) }
                    catch { fail(error) }
                }
                dispatchMain()
            case "--analyze":
                guard args.count == 2 else { throw Problem("Supply a Metal HUD log file.") }
                print(try Frames(log: String(contentsOfFile: args[1], encoding: .utf8)).summary)
            default:
                throw Problem("Use --doctor, --check, --install-standalone, --play, --check-loadingbay, --loadingbay, --client, --download or --analyze <file>.")
            }
            exit(0)
        } catch { fail(error) }
    }

    private static func selected(_ local: Local, _ args: [String]) -> URL {
        if args.count == 2 { return URL(fileURLWithPath: args[1]) }
        if let path = UserDefaults.standard.string(forKey: "runtimePath"), !path.isEmpty {
            return URL(fileURLWithPath: path)
        }
        return local.runtime
    }

    private static func fail(_ error: Error) -> Never {
        FileHandle.standardError.write(Data("Error: \(error.localizedDescription)\n".utf8))
        exit(1)
    }
}
