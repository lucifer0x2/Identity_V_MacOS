import AppKit
import UniformTypeIdentifiers

private final class Viewer: NSObject, NSWindowDelegate {
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1024, height: 650),
                          styleMask: [.titled, .closable, .resizable, .miniaturizable],
                          backing: .buffered, defer: false)
    let canvas = ComparisonView()
    let root: URL

    init(root: URL) {
        self.root = root
        super.init()
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 560, height: 380)
        let button = NSButton(title: "Open PNG…", target: self, action: #selector(choose))
        let slider = NSSlider(value: 0.5, minValue: 0, maxValue: 1, target: self, action: #selector(slide))
        slider.isContinuous = true
        slider.setAccessibilityLabel("Original image coverage")
        let row = NSStackView(views: [button, NSTextField(labelWithString: "Original"), slider,
                                      NSTextField(labelWithString: "Neural detail")])
        row.spacing = 14
        let content = window.contentView!
        for v in [canvas, row] {
            v.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(v)
        }
        NSLayoutConstraint.activate([
            canvas.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            canvas.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            canvas.topAnchor.constraint(equalTo: content.topAnchor),
            canvas.bottomAnchor.constraint(equalTo: row.topAnchor, constant: -12),
            row.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 16),
            row.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -16),
            row.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -12),
            slider.widthAnchor.constraint(greaterThanOrEqualToConstant: 150)
        ])
    }

    func display(_ input: Frame, synthetic: Bool) throws {
        let output = try MetalDetail(frame: input, root: root).render(input)
        let size = NSSize(width: input.width, height: input.height)
        canvas.source = NSImage(cgImage: input.image, size: size)
        canvas.detail = NSImage(cgImage: output.image, size: size)
        canvas.needsDisplay = true
        window.title = "Neural Preview · " + (synthetic ? "Synthetic" : "PNG") + " · " + input.name + " · Metal"
    }

    @objc func slide(_ sender: NSSlider) { canvas.fraction = sender.doubleValue }

    @objc func choose() {
        let picker = NSOpenPanel()
        picker.allowedContentTypes = [.png]
        picker.canChooseDirectories = false
        guard picker.runModal() == .OK, let url = picker.url else { return }
        do { try display(Frame.load(url), synthetic: false) }
        catch { NSAlert(error: error).runModal() }
    }

    func windowWillClose(_ notification: Notification) { NSApp.stop(nil) }
}

@MainActor
func preview(root: URL, input: Frame?) throws {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let viewer = Viewer(root: root)
    try viewer.display(input ?? Frame.pan(0).0, synthetic: input == nil)
    viewer.window.center()
    viewer.window.makeKeyAndOrderFront(nil)
    app.activate(ignoringOtherApps: true)
    withExtendedLifetime(viewer) { app.run() }
}
