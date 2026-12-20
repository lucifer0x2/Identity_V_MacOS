import SwiftUI
import UniformTypeIdentifiers

@main
struct IdentityLauncher: App {
    init() {
        if CommandLine.arguments.count > 1, CommandLine.arguments[1].hasPrefix("--") {
            Command.run(Array(CommandLine.arguments.dropFirst()))
        }
    }

    var body: some Scene {
        Window("Identity V", id: "main") { LauncherView() }
            .windowResizability(.contentSize)
    }
}

struct LauncherView: View {
    @AppStorage("useLoadingBay") private var useLoadingBay = false
    private var local: Local { Local(root: Local.current.root, loadingBay: useLoadingBay) }
    @AppStorage("runtimePath") private var runtimePath = ""
    @AppStorage("sync") private var sync = true
    @AppStorage("hud") private var hud = false
    @State private var busy = false
    @State private var failed = false
    @State private var message = "Run checks to verify the runtime signatures, Windows execution and graphics."
    @State private var game = (try? Local.current.game().lastPathComponent) ?? "Choose after installation"
    @State private var confirmInstall = false
    @State private var confirmStandalone = false
    @State private var confirmDownload = false

    private var runtimeURL: URL {
        runtimePath.isEmpty ? local.runtime : URL(fileURLWithPath: runtimePath)
    }
    private var hasRuntime: Bool {
        FileManager.default.fileExists(atPath: Runtime.locate(in: runtimeURL).appendingPathComponent("runtime.json").path)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Image(systemName: "gamecontroller.fill").font(.largeTitle).foregroundStyle(.teal)
                VStack(alignment: .leading) {
                    Text("Identity V").font(.title.bold())
                    Text("Apple Silicon   /   ARM64 Wine + FEX").foregroundStyle(.secondary)
                }
                Spacer()
                Button("Logs", systemImage: "folder") {
                    do { try local.prepare(); NSWorkspace.shared.open(local.logs) }
                    catch { failure(error) }
                }
            }
            Divider()
            VStack(alignment: .leading, spacing: 14) {
                Picker("Profile", selection: $useLoadingBay) {
                    Text("Standalone").tag(false)
                    Text("Loading Bay").tag(true)
                }.pickerStyle(.segmented)
                    .onChange(of: useLoadingBay) {
                        failed = false
                        message = useLoadingBay
                            ? "Use the separate C: drive in Loading Bay. Keep the original game folder intact."
                            : "Using the original standalone installation."
                    }
                HStack {
                    label("Runtime", hasRuntime ? "FineWine selected" : "Standalone runtime required")
                    Spacer()
                    Button("Download") { confirmDownload = true }
                        .disabled(FileManager.default.fileExists(atPath: local.runtime.path))
                    Button("Choose…") { chooseRuntime() }
                }
                HStack {
                    label("Compatibility", "Windows x86, x64 and D3D11")
                    Spacer()
                    Button("Run checks") { start(.check) }.disabled(!hasRuntime)
                    Menu("Install game") {
                        Button("Identity V standalone (2024)…") { confirmStandalone = true }
                            .disabled(!FileManager.default.fileExists(atPath: local.standaloneInstaller.path))
                        Button("LoadingBay (x64 Windows only)…") { confirmInstall = true }
                    }.fixedSize().disabled(!hasRuntime || useLoadingBay)
                }
                HStack {
                    label("Windows client", useLoadingBay ? "Identity V (working copy)" : game)
                    Spacer()
                    if useLoadingBay {
                        Button("Open Loading Bay") { start(.play) }
                            .disabled(!hasRuntime || (try? local.game()) == nil)
                    } else { Button("Choose .exe…") { chooseGame() } }
                    Button(useLoadingBay ? "Play Identity V" : "Play", systemImage: "play.fill") {
                        start(useLoadingBay ? .client : .play)
                    }.buttonStyle(.borderedProminent)
                        .disabled(!hasRuntime || (useLoadingBay
                            ? !FileManager.default.fileExists(atPath: local.clientPath.path)
                            : (try? local.game()) == nil))
                }
                Divider()
                HStack(spacing: 16) {
                    Toggle("MSync", isOn: $sync)
                    Toggle("Metal HUD & logging", isOn: $hud)
                    Spacer()
                    Button("Analyze log…") { analyze() }
                }
            }.disabled(busy)
            if useLoadingBay {
                GamepadPanel(runtimeURL: runtimeURL, sync: sync)
            }
            HStack {
                if busy { ProgressView().controlSize(.small) }
                Text(message).textSelection(.enabled).foregroundStyle(failed ? Color.red : Color.secondary)
            }.frame(minHeight: 44, alignment: .leading)
        }
        .padding(24).frame(width: 600)
        .modifier(LoginPrompt(busy: $busy, failed: $failed, message: $message))
        .alert("Download standalone FineWine?", isPresented: $confirmDownload) {
            Button("Download") { download() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Third-party nightly build dated 19 Dec 2026 from stoicswe/FineWine on GitHub. The ZIP is checked against the release digest. Run checks separately to execute it.")
        }
        .alert("Run the supplied Windows installer?", isPresented: $confirmInstall) {
            Button("Run installer") { start(.install) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This LoadingBay installer requires x64 Windows and rejected ARM64 Wine. Its original SHA-256 is checked. Use the default C: drive.")
        }
        .alert("Install standalone Identity V?", isPresented: $confirmStandalone) {
            Button("Run installer") { start(.standalone) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("NetEase international client from September 2024. Its SHA-256 is checked against WinGet. Publisher trust is unverified. Install in a new C: folder and use the official updater. Wine can access your Mac files.")
        }
    }

    private func label(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).fontWeight(.medium)
            Text(detail).foregroundStyle(.secondary).font(.callout).lineLimit(1)
        }
    }

    private func chooseRuntime() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.prompt = "Select runtime"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            _ = try Runtime(url)
            runtimePath = url.path
            failed = false
            message = "Selected \(url.lastPathComponent). Run checks to test guest execution."
        } catch { failure(error) }
    }

    private func chooseGame() {
        let panel = NSOpenPanel()
        panel.directoryURL = local.drive
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try local.saveGame(url)
            game = url.lastPathComponent
            failed = false
            message = "Launcher saved."
        } catch { failure(error) }
    }

    private func failure(_ error: Error) { failed = true; message = error.localizedDescription }

    private func analyze() {
        let panel = NSOpenPanel()
        panel.directoryURL = local.logs
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            message = try Frames(log: String(contentsOf: url, encoding: .utf8)).summary
            failed = false
        } catch { failure(error) }
    }

    private func download() {
        failed = false
        busy = true
        message = "Downloading and verifying FineWine…"
        Task {
            defer { busy = false }
            do {
                try await Release.acquire(local)
                runtimePath = ""
                message = "Standalone runtime ready for checks."
            } catch { failure(error) }
        }
    }

    private func start(_ action: Runner.Action) {
        busy = true
        failed = false
        message = "Checking guests and graphics, then waiting for the selected process to exit…"
        let selected = runtimeURL, layout = local, overlay = hud, msync = sync
        Task {
            defer { busy = false }
            do {
                message = try await Task.detached {
                    let runtime = try Runtime(selected)
                    return try Runner(local: layout, runtime: runtime, hud: overlay, sync: msync).perform(action)
                }.value
            } catch { failure(error) }
        }
    }
}
