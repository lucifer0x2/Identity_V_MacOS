import AppKit

// BadgeIcon SOURCE.icns OUTPUT.iconset: the same icon with a band that says TEST, so the two apps are not mixed up.
guard CommandLine.arguments.count == 3, let source = NSImage(contentsOfFile: CommandLine.arguments[1]) else {
    FileHandle.standardError.write(Data("Usage: BadgeIcon SOURCE.icns OUTPUT.iconset\n".utf8))
    exit(1)
}
let folder = URL(fileURLWithPath: CommandLine.arguments[2])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for (points, scale) in [16, 32, 128, 256, 512].flatMap({ size in [1, 2].map { (size, $0) } }) {
    let side = points * scale
    guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8,
                                        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                        bytesPerRow: 0, bitsPerPixel: 0),
          let context = NSGraphicsContext(bitmapImageRep: bitmap) else { exit(1) }
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    let size = CGFloat(side)
    source.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
    let band = NSRect(x: size * 0.18, y: size * 0.09, width: size * 0.64, height: size * 0.24)
    NSColor(srgbRed: 0.80, green: 0.16, blue: 0.12, alpha: 1).setFill()
    NSBezierPath(roundedRect: band, xRadius: band.height * 0.28, yRadius: band.height * 0.28).fill()
    let text = NSAttributedString(string: "TEST", attributes: [
        .font: NSFont.systemFont(ofSize: band.height * 0.74, weight: .heavy), .foregroundColor: NSColor.white
    ])
    let area = text.size()
    text.draw(at: NSPoint(x: band.midX - area.width / 2, y: band.midY - area.height / 2))
    context.flushGraphics()
    guard let png = bitmap.representation(using: .png, properties: [:]) else { exit(1) }
    try png.write(to: folder.appendingPathComponent("icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"))
}
