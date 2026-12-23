import Foundation

enum Command {
    static func run(_ args: [String]) -> Never {
        let loadingBay = ["--check-loadingbay", "--loadingbay", "--client", "--render", "--status"].contains(args.first ?? "")
        let local = Local.active(loadingBay: loadingBay || (args.first == "--check" && Local.current.application != nil))
        do {
            switch args.first {
            case "--render", "--status":
                try render(local, args)
            case "--doctor":
                try Runtime.checkArm64(Bundle.main.executableURL!)
                print("ARM64 launcher")
                if local.application != nil {
                    print("Bundled runtime: " + local.runtime.path)
                    print("Game data: " + local.state.path)
                } else {
                    try local.verifyInstaller()
                    print("Original PE32 installer SHA-256 matched")
                }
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
                let runtime = try Runtime(selected(local, args))
                if runtime.installedFork {
                    try runtime.verifySignatures()
                    print("FineWine local fork · " + runtime.runtimeID)
                }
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
            case "--analyze":
                guard args.count == 2 else { throw Problem("Supply a Metal HUD log file.") }
                print(try Frames(log: String(contentsOfFile: args[1], encoding: .utf8)).summary)
            default:
                throw Problem("Use --doctor, --check, --install-standalone, --play, --check-loadingbay, --loadingbay, --client, --render or --analyze <file>.")
            }
            exit(0)
        } catch { fail(error) }
    }

    private static func render(_ local: Local, _ args: [String]) throws {
        let usage = Problem("Use --status or --render off|on|super [--strength 0-100] [--split|--full] [--detail|--no-detail] [--ssao|--no-ssao] [--nnao|--no-nnao] [--anime|--anime-aa|--no-anime] [runtime].")
        var rest = args.dropFirst()
        var mode: NativeMode?
        var strength: Int?
        var split: Bool?
        var ssao: Bool?
        var nnao: Bool?
        var anime: Int?
        var detail: Bool?
        if args.first == "--render" {
            guard let level = rest.popFirst(), let parsed = NativeMode(rawValue: level.lowercased()) else {
                throw usage
            }
            mode = parsed
            while let flag = rest.first, flag.hasPrefix("--") {
                rest.removeFirst()
                switch flag {
                case "--strength" where strength == nil:
                    guard let value = rest.popFirst(), let amount = Int(value) else { throw usage }
                    strength = amount
                case "--split", "--full":
                    guard split == nil else { throw usage }
                    split = flag == "--split"
                case "--anime", "--anime-aa", "--no-anime":
                    guard anime == nil else { throw usage }
                    anime = flag == "--anime" ? 1 : flag == "--anime-aa" ? 2 : 0
                case "--nnao", "--no-nnao":
                    guard nnao == nil else { throw usage }
                    nnao = flag == "--nnao"
                case "--detail", "--no-detail":
                    guard detail == nil else { throw usage }
                    detail = flag == "--detail"
                case "--ssao", "--no-ssao":
                    guard ssao == nil else { throw usage }
                    ssao = flag == "--ssao"
                default: throw usage
                }
            }
        }
        guard rest.count <= 1, rest.first?.hasPrefix("--") != true else { throw usage }
        let runtime = try Runtime(selected(local, ["--render"] + rest))
        let control = try NativeRender(local, runtime: runtime)
        guard ssao == nil || nnao == nil,
              control.graphics ? (control.shadowSelection || ssao == nil) : nnao == nil && anime == nil else { throw usage }
        if let mode {
            try control.select(mode, strength: strength, split: split, ssao: ssao ?? nnao, anime: anime,
                               detail: detail, classic: control.shadowSelection && ssao != nil)
        }
        let state = try control.settings()
        print("Native SDR requested: " + (control.comparison ? state.summary : state.mode.rawValue.uppercased()))
        if control.comparison { print(state.effective) }
        if control.graphics { print("Scaler requested · " + NativeSettings.scalers[state.anime]) }
        if control.supportsDetail { print("Detail requested · " + (state.detail ? "On" : "Off")) }
        if control.shadowSelection && !state.ssao { print("Shadows · Off") }
        else if control.contact { print("\(state.shadowName) requested \(state.ssao ? "on" : "off") · " + state.contactReport) }
        if let notice = control.depthNotice { print(notice) }
    }

    private static func selected(_ local: Local, _ args: [String]) -> URL {
        if local.application != nil && args.first != "--doctor" { return local.runtime }
        if args.count == 2 { return URL(fileURLWithPath: args[1]) }
        return local.selectedRuntime(UserDefaults.standard.string(forKey: "runtimePath"))
    }

    private static func fail(_ error: Error) -> Never {
        FileHandle.standardError.write(Data("Error: \(error.localizedDescription)\n".utf8))
        exit(1)
    }
}
