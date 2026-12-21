import SwiftUI

// Only the main app uses per-user storage. Developer trials keep their own setup.
struct GameSetup: View {
    private let local = Local.active(loadingBay: true)
    @State private var ready = Local.active(loadingBay: true).hasClient
    @State private var busy = false
    @State private var message = "Choose your trusted Windows game folder containing dwrg.exe. The app will copy it into Application Support."

    var body: some View {
        if local.application == nil || ready {
            LauncherView()
        } else {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 54, height: 54)
                    Text("Set up Identity V").font(.title.bold())
                }
                Text(message).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                HStack {
                    if busy { ProgressView().controlSize(.small) }
                    Spacer()
                    Button("Choose game folder…") { choose() }
                        .buttonStyle(.borderedProminent).disabled(busy)
                }
            }.padding(24).frame(width: 490)
        }
    }

    private func choose() {
        let picker = NSOpenPanel()
        picker.canChooseDirectories = true
        picker.canChooseFiles = false
        picker.prompt = "Copy game"
        guard picker.runModal() == .OK, let folder = picker.url else { return }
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
