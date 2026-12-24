import SwiftUI

// Only the main app uses per-user storage. Developer trials keep their own setup.
struct GameSetup: View {
    private let local = Local.active(loadingBay: true)
    @State private var ready = Local.active(loadingBay: true).hasClient
    @State private var busy = false
    @State private var message = "Download the Windows game directly from Loading Bay or copy a trusted game folder containing dwrg.exe."
    @State private var download: Task<Void, Never>?
    @State private var fraction: Double?
    @State private var paused = false

    var body: some View {
        if local.application == nil || ready {
            LauncherView()
        } else if let test = local.test {
            Text("The test copy of the game is missing at \(test.root.path).").textSelection(.enabled).padding(24).frame(width: 490)
        } else {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 54, height: 54)
                    Text("Set up Identity V").font(.title.bold())
                }
                Text("16.39 GiB download · Allow at least 23 GiB free").foregroundStyle(.secondary)
                Text("Play Identity V opens the official game updater and sign-in. No Loading Bay app is required.")
                    .fixedSize(horizontal: false, vertical: true)
                if let fraction { ProgressView(value: fraction) }
                Text(message).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                HStack {
                    if busy && fraction == nil { ProgressView().controlSize(.small) }
                    Spacer()
                    if let download {
                        Button("Pause") { download.cancel() }
                    } else {
                        Button("Choose game folder…") { choose() }.disabled(busy)
                        Button(paused ? "Resume download" : "Download Identity V") { startDownload() }
                            .buttonStyle(.borderedProminent).disabled(busy)
                    }
                }
            }.padding(24).frame(width: 490)
                .onAppear { paused = FileManager.default.fileExists(atPath: GameDownload(local: local).stage.path) }
                .onDisappear { download?.cancel() }
        }
    }

    private func startDownload() {
        busy = true
        fraction = nil
        message = "Checking compatibility and the official file list…"
        let destination = local
        download = Task {
            defer { busy = false; download = nil }
            do {
                try await Task.detached {
                    let runtime = try Runtime(destination.runtime)
                    _ = try Runner(local: destination, runtime: runtime, hud: false, sync: true).perform(.check)
                }.value
                try Task.checkCancellation()
                let transfer = GameTransfer()
                let package = try await transfer.manifest()
                try await GameDownload(local: destination).install(package, fetch: { try await transfer.chunk($0, $1) }) { bytes in
                    await MainActor.run {
                        fraction = Double(bytes) / Double(package.size)
                        message = bytes == package.size ? "Verifying game files…" :
                            String(format: "%.2f / 16.39 GiB · Downloading and checking files", Double(bytes) / 1_073_741_824)
                    }
                }
                ready = true
            } catch {
                paused = FileManager.default.fileExists(atPath: GameDownload(local: destination).stage.path)
                message = Task.isCancelled ? "Paused. Completed chunks will be reused." : error.localizedDescription
            }
        }
    }

    private func choose() {
        let picker = NSOpenPanel()
        picker.canChooseDirectories = true
        picker.canChooseFiles = false
        picker.prompt = "Copy game"
        guard picker.runModal() == .OK, let folder = picker.url else { return }
        let stage = GameDownload(local: local).stage.path
        let selected = folder.resolvingSymlinksInPath().path
        guard selected != stage && !selected.hasPrefix(stage + "/") else {
            message = "Resume the download to finish checking this folder."
            return
        }
        fraction = nil
        busy = true
        message = "Checking compatibility and copying the game. Keep this window open."
        let destination = local
        Task {
            defer { busy = false }
            do {
                try await Task.detached {
                    try Local.verifyClient(folder.appendingPathComponent("dwrg.exe"))
                    let runtime = try Runtime(destination.runtime)
                    _ = try Runner(local: destination, runtime: runtime, hud: false, sync: true).perform(.check)
                    try destination.importGame(from: folder)
                }.value
                ready = true
            } catch {
                message = error.localizedDescription
            }
        }
    }
}
