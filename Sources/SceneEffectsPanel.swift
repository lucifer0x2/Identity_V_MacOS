import SwiftUI

struct SceneEffectsPanel: View {
    let control: SceneControl
    @State private var state = SceneEffects()
    @State private var dragging = false
    @State private var failure: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Scene effects · Test", systemImage: "sun.max").fontWeight(.medium)
                Spacer()
                Button("All off") { change { $0.on = [] } }.disabled(state.on.isEmpty)
            }
            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 6) {
                ForEach(SceneEffects.all.filter { $0.amount != nil }, id: \.key) { effect in
                    GridRow {
                        toggle(effect)
                        if let amount = effect.amount { strength(amount, of: effect) }
                    }
                }
            }
            HStack(spacing: 24) {
                ForEach(SceneEffects.all.filter { $0.amount == nil }, id: \.key) { effect in
                    toggle(effect).disabled(effect.key == "late_mouse" && !state.on.contains("late"))
                }
            }
            Text(failure ?? "Changes reach the running game within a second. The game has the same switches under View → Picture Effects. Choices made there are not shown here.")
                .font(.callout).foregroundStyle(failure == nil ? Color.secondary : .red)
                .fixedSize(horizontal: false, vertical: true)
        }
        .onAppear { load() }
        .task {
            // Another tool may write the file too.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if !Task.isCancelled && !dragging { load() }
            }
        }
    }

    private func toggle(_ effect: SceneEffects.Effect) -> some View {
        Toggle(effect.title, isOn: Binding(get: { state.on.contains(effect.key) }, set: { on in
            change { if on { $0.on.insert(effect.key) } else { $0.on.remove(effect.key) } }
        })).help(effect.help)
    }

    private func strength(_ amount: String, of effect: SceneEffects.Effect) -> some View {
        HStack {
            Slider(value: Binding(get: { Double(state.amounts[amount] ?? effect.standard) },
                                  set: { state.amounts[amount] = Int($0.rounded()) }), in: 0...100) { editing in
                dragging = editing
                let chosen = state.amounts[amount]
                if !editing { change { $0.amounts[amount] = chosen } }
            }.accessibilityLabel(effect.title + " strength")
            Text("\(state.amounts[amount] ?? effect.standard)%").monospacedDigit().frame(width: 44, alignment: .trailing)
        }.disabled(!state.on.contains(effect.key))
    }

    private func load() {
        do {
            let next = try control.load()
            if next != state { state = next }
            failure = nil
        } catch { failure = error.localizedDescription }
    }

    private func change(_ edit: (inout SceneEffects) -> Void) {
        do { state = try control.change(edit); failure = nil } catch { failure = error.localizedDescription }
    }
}
