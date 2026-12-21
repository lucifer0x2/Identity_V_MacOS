import AppKit
import UniformTypeIdentifiers

private final class GraphicsViewer: NSObject, NSWindowDelegate {
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1120, height: 730),
                          styleMask: [.titled, .closable, .resizable, .miniaturizable],
                          backing: .buffered, defer: false)
    private let canvas = ComparisonView()
    private let left = NSPopUpButton(), right = NSPopUpButton()
    private let ao = NSButton(checkboxWithTitle: "NNAO · Right", target: nil, action: nil)
    private let message = NSTextField(labelWithString: "")
    private let input = NSSegmentedControl(labels: ["Courtyard", "PNG"], trackingMode: .selectOne,
                                           target: nil, action: nil)
    private let pipe: Pipeline
    private var png: Frame?
    private var pair: Geometry?
    private var renderer: Renderer?
    private var shadows = true

    init(pipe: Pipeline, image: Frame?, pair: Geometry?) {
        self.pipe = pipe
        self.pair = pair
        png = image
        super.init()
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 820, height: 480)
        let open = NSButton(title: "Open PNG…", target: self, action: #selector(choose))
        input.target = self
        input.action = #selector(switchScene)
        input.setEnabled(image != nil, forSegment: 1)
        input.selectedSegment = 0
        ao.target = self
        ao.action = #selector(update)
        message.font = .systemFont(ofSize: 12)
        message.textColor = .secondaryLabelColor
        let row = NSStackView(views: [input, open, ao, message])
        row.spacing = 16
        let slider = NSSlider(value: 0.5, minValue: 0, maxValue: 1, target: self, action: #selector(move))
        slider.isContinuous = true
        slider.setAccessibilityLabel("Divider")
        canvas.didDrag = { [weak slider] value in slider?.doubleValue = value }
        for (button, name) in [(left,"Left scaler"),(right,"Right scaler")] {
            button.setAccessibilityLabel(name)
            button.target = self
            button.action = #selector(update)
            button.widthAnchor.constraint(equalToConstant: 158).isActive = true
        }
        let bottom = NSStackView(views: [left, slider, right])
        bottom.spacing = 16
        let view = window.contentView!
        for part in [row, canvas, bottom] {
            part.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(part)
        }
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            row.topAnchor.constraint(equalTo: view.topAnchor, constant: 12),
            row.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -12),
            canvas.topAnchor.constraint(equalTo: row.bottomAnchor, constant: 12),
            canvas.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            canvas.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            canvas.bottomAnchor.constraint(equalTo: bottom.topAnchor, constant: -12),
            bottom.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            bottom.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            bottom.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -12)
        ])
    }

    func load(_ frame: Frame? = nil, paired: Geometry? = nil) throws {
        let current = try Renderer(pipe: pipe, image: frame, pair: paired)
        for button in [left,right] {
            let old = button.titleOfSelectedItem
            button.removeAllItems()
            button.addItems(withTitles: current.choices.map(\.rawValue))
            let fallback: Scaler = button === right ? .standard : .fx
            button.selectItem(withTitle: old ?? fallback.rawValue)
            if button.indexOfSelectedItem < 0 { button.selectItem(at: 0) }
        }
        renderer = current
        ao.isEnabled = current.hasGeometry
        ao.state = current.hasGeometry && shadows ? .on : .off
        message.stringValue = current.hasGeometry ? "Drag the divider to compare both sides."
            : "PNG has no linear depth or surface normals."
        window.title = "Graphics Preview · \(current.width)×\(current.height) → \(2*current.width)×\(2*current.height)"
        try display()
    }

    private func display() throws {
        guard let renderer else { return }
        let l = renderer.choices[left.indexOfSelectedItem], r = renderer.choices[right.indexOfSelectedItem]
        let a = try renderer.render(l)
        let b = try renderer.render(r, ao: ao.state == .on)
        let size = NSSize(width: a.width, height: a.height)
        canvas.source = NSImage(cgImage: a.image, size: size)
        canvas.detail = NSImage(cgImage: b.image, size: size)
        canvas.needsDisplay = true
    }

    @objc private func update() {
        if ao.isEnabled { shadows = ao.state == .on }
        do { try display() } catch { NSAlert(error: error).runModal() }
    }

    @objc private func switchScene() {
        do {
            if input.selectedSegment == 0 { try load() }
            else { try load(png, paired: pair) }
        }
        catch { NSAlert(error: error).runModal() }
    }

    @objc private func move(_ sender: NSSlider) { canvas.fraction = sender.doubleValue }

    @objc private func choose() {
        let picker = NSOpenPanel()
        picker.allowedContentTypes = [.png]
        guard picker.runModal() == .OK, let url = picker.url else { return }
        do {
            let frame = try Frame.load(url)
            try load(frame)
            png = frame
            pair = nil
            input.setEnabled(true, forSegment: 1)
            input.selectedSegment = 1
        } catch { NSAlert(error: error).runModal() }
    }

    func windowWillClose(_ notification: Notification) { NSApp.stop(nil) }
}

@MainActor
func showGraphics(pipe: Pipeline, image: Frame?, pair: Geometry?) throws {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let viewer = GraphicsViewer(pipe: pipe, image: image, pair: pair)
    try viewer.load()
    viewer.window.center()
    viewer.window.makeKeyAndOrderFront(nil)
    app.activate(ignoringOtherApps: true)
    withExtendedLifetime(viewer) { app.run() }
}
