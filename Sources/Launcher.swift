import SwiftUI
import UniformTypeIdentifiers

@main
struct IdentityLauncher: App {
    init() {
        if CommandLine.arguments.count > 1, CommandLine.arguments[1].hasPrefix("--") {
            Command.run(Array(CommandLine.arguments.dropFirst()))
        }
        if let url = Bundle.main.url(forResource: "IdentityV", withExtension: "icns"),
           let icon = NSImage(contentsOf: url) {
            NSApplication.shared.applicationIconImage = icon
        }
    }

    var body: some Scene {
        Window(Local.current.test == nil ? "Identity V" : TestProfile.name, id: "main") { GameSetup() }
            .windowResizability(.contentSize)
    }
}

struct LauncherView: View {
    private static var installed: Local? { Local.active(loadingBay: true).hasClient ? .active(loadingBay: true) : nil }
    @AppStorage("useLoadingBay") private var bay = false
    private var local: Local { Self.installed ?? Local.active(loadingBay: bay) }
    @AppStorage("runtimePath") private var runtimePath = ""
    @AppStorage("sync") private var sync = true
    @AppStorage("hud") private var hud = false
    @State private var busy = false
    @State private var failed = false
    @State private var message = "Play runs compatibility checks, then opens the game for updates and sign-in."
    @State private var game = (try? Local.current.game().lastPathComponent) ?? "Choose after installation"
    @State private var confirmInstall = false
    @State private var confirmStandalone = false

    private var runtimeURL: URL { local.selectedRuntime(runtimePath) }
    private var hasRuntime: Bool {
        FileManager.default.fileExists(atPath: Runtime.locate(in: runtimeURL).appendingPathComponent("runtime.json").path)
    }

    var body: some View {
        let runtime = try? Runtime(runtimeURL)
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 52, height: 52)
                VStack(alignment: .leading) {
                    Text(local.test == nil ? "Identity V" : TestProfile.name).font(.title.bold())
                    Text(local.test?.note ?? (runtime?.installedFork == true
                         ? "FineWine fork · ARM64 + FEX" : "Apple Silicon · ARM64 Wine + FEX")).foregroundStyle(.secondary)
                }
                Spacer()
                Menu("Tools") {
                    if Self.installed != nil {
                        Button("Run checks") { start(.check) }.disabled(busy || !hasRuntime)
                        if (try? local.game()) != nil {
                            Button("Open Loading Bay…") { start(.play) }.disabled(busy || !hasRuntime)
                        }
                        if local.gameRuntime == nil { Button("Choose runtime…") { chooseRuntime() }.disabled(busy) }
                        Divider()
                    }
                    Button("Show logs") {
                        do { try local.prepare(); NSWorkspace.shared.open(local.logs) }
                        catch { failure(error) }
                    }
                    Button("Analyze log…") { analyze() }
                }.fixedSize()
                if Self.installed != nil {
                    Button("Play Identity V", systemImage: "play.fill") { start(.client) }
                        .buttonStyle(.borderedProminent).controlSize(.large)
                        .disabled(busy || !hasRuntime)
                }
            }
            Divider()
            if Self.installed == nil {
                setup.disabled(busy)
                Divider()
            }
            if local.loadingBay, let runtime, let control = try? NativeRender(local, runtime: runtime) {
                NativePanel(control: control).id(runtimeURL)
                Divider()
            }
            if local.loadingBay, let runtime, let scene = SceneControl(local, runtime: runtime) {
                SceneEffectsPanel(control: scene).id(runtimeURL)
                Divider()
            }
            HStack(spacing: 16) {
                Toggle("MSync", isOn: $sync)
                Toggle("Metal HUD & logging", isOn: $hud)
            }.disabled(busy)
            if local.loadingBay {
                GamepadPanel(local: local, runtimeURL: runtimeURL, sync: sync).id(local.root)
            }
            HStack {
                if busy { ProgressView().controlSize(.small) }
                Text(message).textSelection(.enabled).foregroundStyle(failed ? Color.red : Color.secondary)
            }.frame(minHeight: 44, alignment: .leading)
        }
        .padding(24).frame(width: 600)
        .modifier(LoginPrompt(busy: $busy, failed: $failed, message: $message))
    }

    private var setup: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("Setup", selection: $bay) {
                Text("Standalone").tag(false)
                Text("Loading Bay").tag(true)
            }.pickerStyle(.segmented)
            HStack {
                label("Runtime", hasRuntime ? "Local runtime selected" : "Choose a local runtime")
                Spacer()
                Button("Choose…") { chooseRuntime() }.disabled(local.gameRuntime != nil)
            }
            HStack {
                label("Compatibility", "Windows x86, x64 and D3D11")
                Spacer()
                Button("Run checks") { start(.check) }.disabled(!hasRuntime)
                Menu("Install game") {
                    Button("Identity V standalone (2024)…") { confirmStandalone = true }
                        .disabled(!FileManager.default.fileExists(atPath: local.standaloneInstaller.path))
                    Button("LoadingBay (x64 Windows only)…") { confirmInstall = true }
                }.fixedSize().disabled(!hasRuntime || local.loadingBay)
            }
            HStack {
                label("Windows client", bay ? "Loading Bay" : game)
                Spacer()
                if !bay { Button("Choose .exe…") { chooseGame() } }
                Button(bay ? "Open Loading Bay" : "Play") { start(.play) }
                    .disabled(!hasRuntime || (try? local.game()) == nil)
            }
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

    private func start(_ action: Runner.Action) {
        busy = true
        failed = false
        message = action == .check ? "Checking x86, x64 and D3D11…" : "Running checks and waiting for the app to exit…"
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
