import Foundation
import SwiftUI

// A private pipe carries only the selected bindings. Closing it tells the
// helper to release held input, including when the launcher itself exits.
@MainActor
final class GamepadSession: ObservableObject {
    @Published private(set) var status = "Left stick · WASD     Right stick · Camera"
    @Published private(set) var running = false
    @Published private(set) var pending = false

    private var process: Process?
    private var input: FileHandle?
    private var reader: FileHandle?
    private var startTask: Task<Void, Never>?

    func start(runtimeURL: URL, sync: Bool, settings: Data) {
        guard !pending, process == nil else { return }
        pending = true
        status = "Verifying the client and Wine…"
        let local = Local(root: Local.current.root, loadingBay: true)
        let helper = local.resources.appendingPathComponent("gamepad.exe")
        startTask = Task {
            do {
                let runtime = try await Task.detached {
                    _ = try local.client()
                    let runtime = try Runtime(runtimeURL)
                    try runtime.verifySignatures()
                    guard helper.resolvingSymlinksInPath().path == helper.path,
                          try Local.machine(helper) == 0x8664 else {
                        throw Problem("Rebuild IdentityV.app to restore the gamepad helper.")
                    }
                    return runtime
                }.value
                guard !Task.isCancelled else { return }
                let child = Process()
                child.executableURL = runtime.loader
                child.currentDirectoryURL = local.resources
                child.arguments = [helper.path]
                child.environment = runtime.environment(local, hud: false, sync: sync)
                let config = Pipe(), updates = Pipe()
                child.standardInput = config
                child.standardOutput = updates
                child.standardError = FileHandle.nullDevice
                child.terminationHandler = { [weak self] child in
                    Task { @MainActor in self?.finished(child) }
                }
                try child.run()
                process = child
                input = config.fileHandleForWriting
                _ = fcntl(config.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
                reader = updates.fileHandleForReading
                reader?.readabilityHandler = { [weak self] file in
                    let data = file.availableData
                    guard let last = data.last else {
                        file.readabilityHandler = nil
                        return
                    }
                    Task { @MainActor in
                        guard let self, self.process === child, self.running else { return }
                        self.status = Self.message(last)
                    }
                }
                status = "Waiting for controller…"
                running = true
                update(settings)
            } catch {
                guard !Task.isCancelled else { return }
                status = error.localizedDescription
            }
            pending = false
        }
    }

    func update(_ settings: Data) {
        guard running, let input else { return }
        do { try input.write(contentsOf: settings) }
        catch { stop() }
    }

    func stop() {
        startTask?.cancel()
        startTask = nil
        running = false
        pending = process != nil
        try? input?.close()
        input = nil
        status = "Gamepad off"
    }

    private func finished(_ child: Process) {
        guard process === child else { return }
        let unexpected = running
        reader?.readabilityHandler = nil
        reader = nil
        process = nil
        stop()
        if unexpected {
            switch child.terminationStatus {
            case 2: status = "Another launcher already controls this gamepad."
            case 5: status = "Wine could not send a key or mouse event."
            default: status = "Gamepad helper exited (\(child.terminationStatus))."
            }
        }
    }

    private static func message(_ byte: UInt8) -> String {
        switch byte {
        case 67: return "Connect an Xbox-compatible gamepad."
        case 70: return "Ready · Switch to the Identity V game window."
        case 78: return "Center both sticks and release all buttons."
        case 80: return "Paused · Press Menu in game to resume."
        case 65: return "Active · Press Menu to pause."
        default: return "Waiting for controller…"
        }
    }
}
