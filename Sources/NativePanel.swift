import SwiftUI

struct NativePanel: View {
    let control: NativeRender
    @State private var state = NativeSettings()
    @State private var failure: String?
    @State private var menu: NativeMenu?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label(control.depthNotice ?? (control.graphics ? "Graphics · Experimental" : control.contact ? "Native · Experimental" : "Graphics"),
                      systemImage: "slider.horizontal.3").fontWeight(.medium)
                Spacer()
                Picker("Native effects", selection: Binding(get: { state.mode }, set: { choose($0) })) {
                    ForEach(NativeMode.allCases, id: \.self) { level in
                        Text(level.rawValue.uppercased()).tag(level)
                    }
                }
                .labelsHidden().pickerStyle(.segmented).frame(width: 245)
            }
            if control.comparison {
                HStack(spacing: 12) {
                    Slider(value: Binding(get: { Double(state.strength) },
                                          set: { choose(nil, strength: Int($0)) }), in: 0...100, step: 1) {
                        Text("Strength")
                    }
                    Text("\(state.strength)%").monospacedDigit().frame(width: 44, alignment: .trailing)
                    Toggle("Split · OFF left", isOn: Binding(get: { state.split },
                                                            set: { choose(nil, split: $0) }))
                }
            }
            if control.contact {
                HStack {
                    if control.supportsDetail {
                        Toggle("Detail", isOn: Binding(get: { state.detail }, set: { choose(nil, detail: $0) }))
                            .help("Boost texture contrast in SUPER, including at direct resolution.")
                    }
                    if control.graphics {
                        Toggle("Anime4K 3D", isOn: Binding(get: { state.anime != 0 },
                                                          set: { choose(nil, anime: $0 ? 1 : 0) }))
                            .toggleStyle(.switch)
                        Toggle("AA", isOn: Binding(get: { state.anime == 2 },
                                                  set: { choose(nil, anime: $0 ? 2 : 1) }))
                            .disabled(state.anime == 0)
                        Spacer()
                    }
                    if control.shadowSelection {
                        Picker("Shadows", selection: Binding(get: { state.ssao ? state.shadowName : "Off" },
                            set: { choose(nil, ssao: $0 != "Off", classic: $0 == "SSAO" || ($0 == "Off" && state.classic)) })) {
                            ForEach(["Off", "SSAO", "NNAO"], id: \.self) { Text($0) }
                        }.fixedSize()
                    } else {
                        Toggle(state.shadowName, isOn: Binding(get: { state.ssao }, set: { choose(nil, ssao: $0) }))
                            .toggleStyle(.switch)
                    }
                }
                if state.ssao { Text(state.contactReport).font(.callout).foregroundStyle(.secondary) }
                if state.anime != 0 {
                    Text("Anime4K needs 2×. In the game, choose View → MetalFX Upscaling.").font(.callout)
                }
            }
            Text(failure ?? (control.comparison ? state.effective :
                  "Live on matching SDR frames. ON adjusts tone. SUPER also sharpens detail."))
                .font(.callout).foregroundStyle(failure == nil ? Color.secondary : .red)
        }
        .onAppear {
            refresh()
            if control.comparison && menu == nil {
                let shortcuts = NativeMenu(control: control)
                shortcuts.install()
                menu = shortcuts
            }
        }
        .onDisappear {
            menu?.remove()
            menu = nil
        }
        .task {
            while control.comparison && !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(650))
                if !Task.isCancelled { refresh() }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refresh()
        }
    }

    private func refresh() {
        do {
            state = try control.settings()
            failure = nil
        } catch { failure = error.localizedDescription }
    }

    private func choose(_ next: NativeMode?, strength: Int? = nil, split: Bool? = nil, ssao: Bool? = nil,
                        anime: Int? = nil, detail: Bool? = nil, classic: Bool = false) {
        do {
            try control.select(next, strength: strength, split: split, ssao: ssao, anime: anime, detail: detail, classic: classic)
            refresh()
        } catch { failure = error.localizedDescription }
    }
}
