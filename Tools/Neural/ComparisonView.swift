import AppKit

final class ComparisonView: NSView {
    var source: NSImage?
    var detail: NSImage?
    var fraction = 0.5 { didSet { needsDisplay = true } }

    var didDrag: ((Double) -> Void)?
    private var picture = NSRect.zero

    override func mouseDown(with event: NSEvent) { mouseDragged(with: event) }
    override func mouseDragged(with event: NSEvent) {
        guard let didDrag, picture.width > 0 else { return }
        let point = convert(event.locationInWindow, from: nil)
        fraction = min(1, max(0, (point.x-picture.minX)/picture.width))
        didDrag(fraction)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.setFill()
        bounds.fill()
        guard let a = source, let b = detail else { return }
        let scale = min(bounds.width/a.size.width, bounds.height/a.size.height)
        let w = a.size.width*scale, h = a.size.height*scale
        let rect = NSRect(x: bounds.midX-w/2, y: bounds.midY-h/2, width: w, height: h)
        picture = rect
        let divider = rect.minX + fraction*w
        a.draw(in: rect)
        NSGraphicsContext.saveGraphicsState()
        NSRect(x: divider, y: rect.minY, width: rect.maxX-divider, height: h).clip()
        b.draw(in: rect)
        NSGraphicsContext.restoreGraphicsState()
        if fraction > 0 && fraction < 1 {
            NSColor.white.setFill()
            NSRect(x: divider, y: rect.minY, width: 1, height: h).fill()
        }
    }
}
