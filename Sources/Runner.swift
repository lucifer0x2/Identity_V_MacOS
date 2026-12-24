import Foundation

struct Runner {
    let local: Local
    let runtime: Runtime
    let hud: Bool
    let sync: Bool

    enum Action { case check, install, standalone, play, client }

    func perform(_ action: Action) throws -> String {
        try runtime.verifySignatures()
        try local.prepare()
        let clientLock = action == .client ? try lockClient(local.client()) : nil
        defer { try? clientLock?.close() }
        if action == .install || action == .standalone {
            try local.verifyInstaller(standalone: action == .standalone)
        }
        let logURL = local.logs.appendingPathComponent("\(Int(Date().timeIntervalSince1970))-\(action)-\(UUID().uuidString.prefix(6)).log")
        FileManager.default.createFile(atPath: logURL.path, contents: nil, attributes: [.posixPermissions: 0o600])
        let log = try FileHandle(forWritingTo: logURL)
        defer { try? log.close() }
        func note(_ text: String) {
            try? log.write(contentsOf: Data((text + "\n").utf8))
        }
        note("ARM64 • \(ProcessInfo.processInfo.operatingSystemVersionString) • MSync requested: \(sync)")
        if runtime.installedFork { note("FineWine local fork · " + runtime.runtimeID) }
        let probes = [("386", UInt16(0x14c), Int32(37)), ("amd64", 0x8664, 38)]
        for (name, arch, status) in probes {
            let probe = local.resources.appendingPathComponent("check-\(name).exe")
            guard try Local.machine(probe) == arch else { throw Problem("Invalid \(name) probe.") }
            for graphics in [false, true] {
                let label = "\(name) " + (graphics ? "D3D11 device" : "execution")
                note("Checking \(label)")
                let code = try run(probe, arguments: graphics ? ["graphics"] : [], probe: true, log: log)
                note("\(label) exit \(code), expected \(status)")
                guard code == status else {
                    throw Problem("\(label) failed (exit \(code)). See \(logURL.lastPathComponent).")
                }
            }
        }
        if action == .client { try local.test?.checkAlone() } // The other app may have started during the checks.
        let program: URL
        switch action {
        case .check: return "x86 and x64 execution and D3D11 device creation passed."
        case .install: program = local.installer
        case .standalone: program = local.standaloneInstaller
        case .play: program = try local.game()
        case .client: program = try local.client()
        }
        note("Starting \(program.lastPathComponent), Metal HUD requested: \(hud)")
        let rendererPath = try local.rendererLogPath(for: logURL)
        if rendererPath != nil { note("DXMT log directory requested for launcher and children") }
        var arguments = action == .install ? ["/LOG"] : []
        if action == .play && local.loadingBay {
            // Original LoadingBay internet shortcut for the international game.
            arguments = ["loadingbay://mygame/?gameId=40"]
        }
        let native = action == .client && runtime.nativeControl
        if native {
            let mode = try NativeRender(local, runtime: runtime).current()
            note("IDV Native requested: \(mode.rawValue)")
        }
        let code = try run(program, arguments: arguments,
                           probe: false, log: log, rendererPath: rendererPath, native: native)
        note("\(program.lastPathComponent) exit \(code)")
        if action == .install && code == 1 {
            throw Problem("LoadingBay setup failed to initialize. Its x64-only installer excludes ARM64 Windows. See \(logURL.lastPathComponent).")
        }
        guard code == 0 else { throw Problem("\(program.lastPathComponent) exited with code \(code). See \(logURL.lastPathComponent).") }
        if action == .client { return "Identity V exited." }
        return action != .play
            ? "Setup process exited. Once installation finishes, select the installed launcher."
            : "Launcher process exited. A separate game window may still be running."
    }

    func lockClient(_ file: URL) throws -> FileHandle {
        try local.test?.checkAlone()
        let fd = open(file.deletingLastPathComponent().path, O_RDONLY | O_DIRECTORY | O_CLOEXEC)
        guard fd >= 0 else { throw Problem("Could not open the client folder.") }
        let lock = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        guard flock(fd, LOCK_EX | LOCK_NB) == 0 else {
            throw Problem("Another Identity V launch is in progress.")
        }
        // Wine's server keeps the PE open even when the game was started outside this app.
        let check = Process()
        check.executableURL = URL(fileURLWithPath: "/usr/sbin/lsof")
        check.arguments = ["-nP", "-t", "-a", "-c", "wineserver", file.path]
        check.standardOutput = FileHandle.nullDevice
        try check.run()
        check.waitUntilExit()
        guard check.terminationReason == .exit, check.terminationStatus == 1 else {
            throw Problem("Identity V may already be running. Check its window before reopening.")
        }
        return lock
    }

    private func run(_ exe: URL, arguments: [String], probe: Bool, log: FileHandle,
                     rendererPath: String? = nil, native: Bool = false) throws -> Int32 {
        try Runtime.checkArm64(runtime.loader)
        try Runtime.checkArm64(runtime.server)
        let p = Process()
        p.currentDirectoryURL = exe.deletingLastPathComponent()
        (p.executableURL, p.arguments) = try runtime.command(local, [exe.path] + arguments)
        var env = runtime.environment(local, hud: !probe && hud, sync: sync)
        // Prepare a fresh prefix without offering optional Mono or Gecko downloads.
        // Restore normal DLL resolution for the official game and maintenance launcher.
        if probe { env["WINEDLLOVERRIDES", default: ""] += ";mscoree=d;mshtml=d" }
        if let path = rendererPath { env["DXMT_LOG_PATH"] = path }
        if native {
            // Enable only for a requested diagnostic launch. The separate helper
            // never inherits this setting, so it cannot account for client polls.
            if ProcessInfo.processInfo.environment["IDV_TRACE_XINPUT"] == "1" {
                env["WINEDEBUG"] = "fixme-all,+pid,trace+xinput"
            }
            env["IDV_NATIVE_RENDER"] = runtime.nativeGraphics ? "v4" : runtime.nativeSSAO ? "v3" : (runtime.nativeComparison ? "v2" : "v1")
            env["FINEWINE_METALFX_AUTO"] = "0"
            env["DXMT_LOG_LEVEL"] = "info"
        }
        p.environment = env
        p.standardOutput = log
        p.standardError = log
        let done = DispatchSemaphore(value: 0)
        p.terminationHandler = { _ in done.signal() }
        try p.run()
        if done.wait(timeout: probe ? .now() + 120 : .distantFuture) == .timedOut {
            if p.isRunning { p.terminate() }
            throw Problem("Probe timed out. Check the Wine log and any open setup dialogs.")
        }
        guard p.terminationReason == .exit else { throw Problem("Wine terminated unexpectedly. Check Logs.") }
        return p.terminationStatus
    }
}
