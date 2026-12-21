import SwiftUI

struct NativePanel: View {
    let control: NativeRender
    @State private var mode = NativeMode.off
    @State private var failure: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label("Native · SDR", systemImage: "slider.horizontal.3").fontWeight(.medium)
                Spacer()
                Picker("Native effects", selection: Binding(get: { mode }, set: choose)) {
                    ForEach(NativeMode.allCases, id: \.self) { level in
                        Text(level.rawValue.uppercased()).tag(level)
                    }
                }
                .labelsHidden().pickerStyle(.segmented).frame(width: 245)
            }
            Text(failure ?? "Live on matching SDR frames. ON adjusts tone. SUPER also sharpens detail.")
                .font(.callout).foregroundStyle(failure == nil ? Color.secondary : .red)
        }
        .onAppear(perform: refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refresh()
        }
    }

    private func refresh() {
        do {
            mode = try control.current()
            failure = nil
        } catch { failure = error.localizedDescription }
    }

    private func choose(_ next: NativeMode) {
        do {
            try control.select(next)
            refresh()
        } catch { failure = error.localizedDescription }
    }
}
