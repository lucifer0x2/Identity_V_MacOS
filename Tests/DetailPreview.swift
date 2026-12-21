import AppKit
import Metal

// Optional desktop inspection of the same presentation kernel used by the tests.
private final class DetailWindow: NSObject, NSWindowDelegate {
    func windowWillClose(_ notification: Notification) { NSApp.stop(nil) }
}

extension NativeMetalTests {
    static func showDetail(queue: MTLCommandQueue, pipeline: MTLComputePipelineState,
                           measurements: [String]) throws {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let w = 960, h = 432
        let source = Frame.pan(0, width: w, height: h).0
        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: w, height: h,
                                                            mipmapped: false)
        desc.storageMode = .shared
        desc.usage = [.shaderRead, .shaderWrite]
        let input = queue.device.makeTexture(descriptor: desc)!
        let output = queue.device.makeTexture(descriptor: desc)!
        let region = MTLRegionMake2D(0, 0, w, h)
        input.replace(region: region, mipmapLevel: 0, withBytes: source.pixels, bytesPerRow: w*4)
        func render(_ mode: UInt32) throws -> NSImage {
            let command = queue.makeCommandBuffer()!
            let encoder = command.makeComputeCommandEncoder()!
            encoder.setComputePipelineState(pipeline)
            encoder.setTexture(input, index: 0)
            encoder.setTexture(output, index: 1)
            var state = SIMD2<UInt32>(mode, 0)
            encoder.setBytes(&state, length: 8, index: 0)
            encoder.dispatchThreads(MTLSize(width: w, height: h, depth: 1),
                                    threadsPerThreadgroup: MTLSize(width: 8, height: 8, depth: 1))
            encoder.endEncoding()
            command.commit()
            command.waitUntilCompleted()
            if let error = command.error { throw error }
            var result = source
            output.getBytes(&result.pixels, bytesPerRow: w*4, from: region, mipmapLevel: 0)
            return NSImage(cgImage: result.image, size: NSSize(width: w, height: h))
        }
        let canvas = ComparisonView(frame: NSRect(x: 0, y: 76, width: w, height: h))
        canvas.source = try render(0x02006402)
        canvas.detail = try render(0x02046402)
        canvas.didDrag = { _ in }
        let display = NSWindow(contentRect: NSRect(x: 0, y: 0, width: w, height: h+76),
                               styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        let delegate = DetailWindow()
        display.delegate = delegate
        display.isReleasedWhenClosed = false
        display.title = "SUPER   |   SUPER + Detail     ·     Drag across the pattern"
        display.contentView?.addSubview(canvas)
        let summary = NSTextField(labelWithString: "Metal checks passed    ·    Synthetic peak-to-peak contrast (8-bit)")
        summary.frame = NSRect(x: 16, y: 48, width: w-32, height: 20)
        display.contentView?.addSubview(summary)
        for i in 0..<2 {
            let row = measurements[(i*3)..<(i*3+3)].joined(separator: "          ")
            let label = NSTextField(labelWithString: row)
            label.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
            label.frame = NSRect(x: 16, y: 27-19*i, width: w-32, height: 18)
            display.contentView?.addSubview(label)
        }
        display.center()
        display.makeKeyAndOrderFront(nil)
        withExtendedLifetime(delegate) { app.run() }
    }
}
