import CoreGraphics
import Foundation
import ImageIO

typealias Pixel = SIMD4<UInt8>

struct Failure: LocalizedError {
    let errorDescription: String?
    init(_ reason: String) { errorDescription = reason }
}

struct Frame {
    let width: Int, height: Int
    var pixels: [Pixel]
    var name: String { "\(width)x\(height)" }
    var luma: [Float] {
        pixels.map { p in
            (0.2126 * Float(p.x) + 0.7152 * Float(p.y) + 0.0722 * Float(p.z)) / 255
        }
    }

    private static let space = CGColorSpace(name: CGColorSpace.sRGB)!
    private static let alpha = CGImageAlphaInfo.premultipliedLast.rawValue

    static func load(_ url: URL) throws -> Frame {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              CGImageSourceGetType(source) as String? == "public.png",
              let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = info[kCGImagePropertyPixelWidth] as? Int, let h = info[kCGImagePropertyPixelHeight] as? Int,
              (8...4096).contains(w), (8...4096).contains(h), w*h <= 9_000_000,
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              image.width == w, image.height == h else {
            throw Failure("Choose a PNG with sides of 8–4096 pixels and at most 9 megapixels.")
        }
        var pixels = [Pixel](repeating: .zero, count: w*h)
        try pixels.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(data: bytes.baseAddress, width: w, height: h,
                                          bitsPerComponent: 8, bytesPerRow: w*4, space: space,
                                          bitmapInfo: alpha) else { throw Failure("Cannot decode PNG.") }
            context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        return Frame(width: w, height: h, pixels: pixels)
    }

    var image: CGImage {
        let data = pixels.withUnsafeBytes { Data($0) }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                       bytesPerRow: width * 4, space: Self.space, bitmapInfo: .init(rawValue: Self.alpha),
                       provider: CGDataProvider(data: data as CFData)!, decode: nil,
                       shouldInterpolate: false, intent: .defaultIntent)!
    }

    // A held-out integer pan across texture, thin lines, silhouettes and a fixed HUD.
    static func pan(_ offset: Int, width w: Int = 512, height h: Int = 288,
                    rings: Bool = false) -> (Frame, Frame) {
        var ground = [Pixel](repeating: .zero, count: w*h)
        for y in 0..<h {
            for x in 0..<w {
                let u = x + offset
                let bars = (u / 5 + y / 13) % 2 == 0 ? 12 : -12
                var value = (u % 240 < 120 ? 72 : 165) + bars + (u + y*2) % 24
                if (u + 3*y) % 41 < 2 { value += 32 }
                let dx = u % 240 - 120, dy = y % 144 - 72
                if dx*dx + dy*dy < 42*42 { value = 46 + (u/3 + y/7) % 3 * 15 }
                if rings {
                    let distance = hypot(Double(u-w/2), Double(y-h/2))
                    value = 118 + Int(52 * cos(0.005 * distance * distance))
                }
                ground[y*w+x] = Pixel(UInt8(value+8), UInt8(value), UInt8(value-16), 255)
            }
        }
        var input = ground
        for y in 1..<(h-1) {
            for x in 1..<(w-1) {
                let i = y*w+x
                for c in 0..<3 {
                    let a = Int(ground[i-1][c]) + Int(ground[i+1][c])
                    let b = Int(ground[i-w][c]) + Int(ground[i+w][c])
                    if rings {
                        // Different blur kernel for the second scene, including diagonals.
                        let corners = [i-w-1,i-w+1,i+w-1,i+w+1].reduce(0) { $0 + Int(ground[$1][c]) }
                        input[i][c] = UInt8((corners + 6*(a+b) + 36*Int(ground[i][c]) + 32)/64)
                    } else {
                        input[i][c] = UInt8((a+b+4*Int(ground[i][c])+4)/8)
                    }
                }
            }
        }
        for i in 0..<(24*w) {
            let glyph = i/w > 4 && i/w < 20 && (i%w)%14 < 3
            ground[i] = glyph ? Pixel(246, 246, 246, 255) : Pixel(18, 18, 18, 255)
            input[i] = ground[i]
        }
        return (Frame(width: w, height: h, pixels: input), Frame(width: w, height: h, pixels: ground))
    }
}
