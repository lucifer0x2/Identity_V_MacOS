import SwiftUI

struct GamepadPanel: View {
    let local: Local
    let runtimeURL: URL
    let sync: Bool
    @StateObject private var session = GamepadSession()
    @State private var editing = false
    @AppStorage("gamepad.v1") private var saved = Data()
    @AppStorage("gamepad.leftStick.game") private var gameStick = false

    // Speed in hundreds of counts per second, dead zone in percent, then
    // single-key bindings in the order expected by Gamepad/mapping.go.
    private static let defaults: [UInt8] = [14, 23, 57, 29, 16, 18, 42, 33, 129, 128, 2, 3, 4, 5]
    private static let buttons = ["A", "B", "X", "Y", "LB", "RB", "LT", "RT",
                                  "D-pad ↑", "D-pad ↓", "D-pad ←", "D-pad →"]
    private static let choices: [(String, UInt8)] = [
        ("Off", 0), ("Left click", 128), ("Right click", 129),
        ("Space", 57), ("Shift", 42), ("Control", 29),
        ("1", 2), ("2", 3), ("3", 4), ("4", 5),
        ("Q", 16), ("E", 18), ("R", 19), ("T", 20), ("I", 23), ("P", 25),
        ("F", 33), ("G", 34), ("Z", 44), ("X", 45), ("C", 46), ("V", 47),
        ("B", 48), ("N", 49), ("M", 50)
    ]

    private var settings: [UInt8] {
        let values = Array(saved)
        guard values.count == Self.defaults.count, (4...32).contains(values[0]),
              (10...40).contains(values[1]),
              values.dropFirst(2).allSatisfy({ key in Self.choices.contains { $0.1 == key } })
        else { return Self.defaults }
        return values
    }

    // Keep persisted v1 bindings compatible. Only the private pipe adds the mode.
    private var packet: Data { Data(settings + [gameStick ? 1 : 0]) }

    private func binding(_ index: Int) -> Binding<UInt8> {
        Binding(get: { settings[index] }, set: { value in
            var next = settings
            next[index] = value
            saved = Data(next)
        })
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Label("Gamepad", systemImage: "gamecontroller").fontWeight(.medium)
                Text(session.status).font(.callout).foregroundStyle(.secondary)
                    .lineLimit(2).help(session.status)
            }
            Spacer()
            Picker("Left stick", selection: $gameStick) {
                Text("WASD").tag(false)
                Text("Game only").tag(true)
            }
            .fixedSize()
            .help("Game only stops sending WASD. If movement stops, switch back to WASD.")
            Button("Bindings…") { editing = true }
                .popover(isPresented: $editing) { editor }
            Button(session.running ? "Stop" : "Enable") {
                if session.running { session.stop() }
                else { session.start(local: local, runtimeURL: runtimeURL, sync: sync, settings: packet) }
            }.disabled(session.pending)
        }
        .onChange(of: packet) { session.update(packet) }
        .onDisappear { session.stop() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
            session.stop()
        }
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Gamepad bindings").font(.headline)
            Text(gameStick
                 ? "Game only leaves the left stick to the game. If movement stops, choose WASD. Menu pauses the helper only."
                 : "Left stick · WASD     Right stick · Camera\nMenu · Pause or resume while playing")
                .foregroundStyle(.secondary)
            slider("Camera speed", index: 0, range: 4...32)
            slider("Dead zone", index: 1, range: 10...40)
            Divider()
            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 8) {
                ForEach(0..<6, id: \.self) { row in
                    GridRow {
                        ForEach(0..<2, id: \.self) { column in
                            let i = row * 2 + column
                            Text(Self.buttons[i])
                            Picker(Self.buttons[i], selection: binding(i + 2)) {
                                ForEach(Self.choices, id: \.1) { pair in
                                    Text(pair.0).tag(pair.1)
                                }
                            }.labelsHidden().frame(width: 114)
                        }
                    }
                }
            }
            Divider()
            HStack {
                Button("Restore defaults") {
                    saved = Data(Self.defaults)
                    gameStick = false
                }
                Spacer()
                Button("Done") { editing = false }.keyboardShortcut(.defaultAction)
            }
        }.padding(18).frame(width: 408)
    }

    private func slider(_ name: String, index: Int, range: ClosedRange<Double>) -> some View {
        let item = binding(index)
        return HStack {
            Text(name).frame(width: 106, alignment: .leading)
            Slider(value: Binding(get: { Double(item.wrappedValue) },
                                  set: { item.wrappedValue = UInt8($0.rounded()) }),
                   in: range, step: 1).accessibilityLabel(name)
            Text(index == 0 ? "\(Int(settings[0]) * 100)" : "\(settings[1])%")
                .monospacedDigit().frame(width: 48, alignment: .trailing)
        }
    }
}
