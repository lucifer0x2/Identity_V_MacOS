import Foundation
import Metal

// No game data or DXMT handles enter this offline probe.
private struct Pair {
    var colorFrame = 1, depthFrame: Int? = 1
    var beforeHUD = true, scaled = false, uniqueView = true

    var usable: Bool { depthFrame == colorFrame && beforeHUD && !scaled && uniqueView }
}

private struct Probe {
    let queue: MTLCommandQueue
    let pipeline: MTLComputePipelineState
    let color, depth, output: MTLTexture
    let width, height: Int

    init(_ queue: MTLCommandQueue, _ pipeline: MTLComputePipelineState, _ w: Int, _ h: Int) {
        self.queue = queue
        self.pipeline = pipeline
        width = w
        height = h
        func make(_ format: MTLPixelFormat) -> MTLTexture {
            let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: w,
                                                                height: h, mipmapped: false)
            desc.storageMode = .shared
            desc.usage = [.shaderRead, .shaderWrite]
            return queue.device.makeTexture(descriptor: desc)!
        }
        color = make(.rgba8Unorm)
        depth = make(.r32Float)
        output = make(.rgba8Unorm)
    }

    var region: MTLRegion { MTLRegionMake2D(0, 0, width, height) }

    // Match every source pixel against the fixture geometry before dispatch.
    func load(x: Int, reverse: Bool = false, guest: Data? = nil) -> [UInt8] {
        let count = width * height
        var rgba = [UInt8](repeating: 0, count: count*4)
        var z = [Float](repeating: 0, count: count)
        if let guest {
            precondition(guest.count == count*8)
            rgba = Array(guest.prefix(count*4))
            _ = z.withUnsafeMutableBytes { guest.copyBytes(to: $0, from: count*4..<count*8) }
        }
        for i in 0..<count {
            let near = (x..<x+32).contains(i % width) && (8..<48).contains(i / width)
            let expected: Float = near != reverse ? 0.25 : 0.75
            if guest != nil {
                let red = expected == 0.25
                precondition(abs(z[i] - expected) <= 1e-7 && rgba[i*4] == (red ? 255 : 0)
                             && rgba[i*4+2] == (red ? 0 : 255) && rgba[i*4+1] == 0 && rgba[i*4+3] == 255)
            } else {
                z[i] = expected
                rgba[i*4 + (near ? 0 : 2)] = 255
                rgba[i*4+3] = 129
            }
        }
        color.replace(region: region, mipmapLevel: 0, withBytes: rgba, bytesPerRow: width*4)
        depth.replace(region: region, mipmapLevel: 0, withBytes: z, bytesPerRow: width*4)
        return rgba
    }

    func dispatch(_ amount: UInt32, reverse: Bool = false, split: Bool = false,
                  pair: Pair = Pair(), mismatch: MTLTexture? = nil) throws -> Double {
        let buffer = queue.makeCommandBuffer()!
        let encoder = buffer.makeComputeCommandEncoder()!
        encoder.setComputePipelineState(pipeline)
        encoder.setTexture(color, index: 0)
        encoder.setTexture(mismatch ?? depth, index: 1)
        encoder.setTexture(output, index: 2)
        var params = SIMD4<UInt32>(pair.usable ? amount : 0, reverse ? 1 : 0, split ? 1 : 0, 0)
        encoder.setBytes(&params, length: 16, index: 0)
        encoder.dispatchThreads(MTLSize(width: width, height: height, depth: 1),
                                threadsPerThreadgroup: MTLSize(width: 16, height: 8, depth: 1))
        encoder.endEncoding()
        buffer.commit()
        buffer.waitUntilCompleted()
        if let error = buffer.error { throw error }
        return 1000 * (buffer.gpuEndTime - buffer.gpuStartTime)
    }

    func pixels() -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: width*height*4)
        output.getBytes(&bytes, bytesPerRow: width*4, from: region, mipmapLevel: 0)
        return bytes
    }

    func verify(x: Int, reverse: Bool = false, guest: Data? = nil) throws -> [UInt8] {
        let original = load(x: x, reverse: reverse, guest: guest)
        _ = try dispatch(100, reverse: reverse)
        let full = pixels()
        _ = try dispatch(100, reverse: reverse, split: true)
        let split = pixels()
        var changed = 0
        for i in 0..<width*height {
            let u = i % width, v = i / width
            let dx = max(x-u, u-x-31, 0), dy = max(8-v, v-47, 0)
            for c in 0..<4 {
                let k = 4*i+c
                precondition(split[k] == (u < width/2 ? original[k] : full[k]))
                if original[k] == full[k] { continue }
                precondition(c == 2 && max(dx,dy) <= 3 && dx+dy > 0)
                precondition(full[k] >= 216 && full[k] < original[k])
                changed += 1
            }
        }
        precondition(changed > 0 && full[((20*width+x-1)*4)+2] < 255)
        print("Contact \(width)×\(height) x=\(x) reverse=\(reverse) changed=\(changed) guest=\(guest != nil)")
        _ = try dispatch(0)
        precondition(pixels() == original)
        return full
    }
}

@main
struct ContactTests {
    static func main() throws {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            print("SKIP contact checks (no GPU)")
            return
        }
        let source = try String(contentsOfFile: "Tests/Contact.metal", encoding: .utf8)
        let library = try device.makeLibrary(source: source, options: nil)
        let pipeline = try device.makeComputePipelineState(function: library.makeFunction(name: "probeContact")!)
        if CommandLine.arguments.count == 2 {
            let data = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
            _ = try Probe(queue, pipeline, 160, 90).verify(x: 32, guest: data)
            return
        }
        let small = Probe(queue, pipeline, 128, 72)
        let a = try small.verify(x: 40)
        let b = try small.verify(x: 41)
        for y in 0..<72 {
            let i = y*128*4
            precondition(a[i..<i+508] == b[i+4..<i+512])
        }
        let reverse = try small.verify(x: 40, reverse: true)
        precondition(a == reverse)
        _ = try small.verify(x: 86, reverse: true)
        let resized = Probe(queue, pipeline, 160, 90)
        _ = try resized.verify(x: 64)
        let original = resized.load(x: 64)
        for pair in [Pair(depthFrame: nil), Pair(depthFrame: 0), Pair(beforeHUD: false),
                     Pair(scaled: true), Pair(uniqueView: false)] {
            _ = try resized.dispatch(100, pair: pair)
            precondition(resized.pixels() == original)
        }
        _ = try resized.dispatch(100, mismatch: small.depth)
        precondition(resized.pixels() == original)
        print("Contact motion, cut, resize, split, alpha, OFF and fallback checks passed.")
        let bench = Probe(queue, pipeline, 1920, 1080)
        _ = bench.load(x: 960)
        var off = [Double](), on = [Double]()
        for i in 0..<26 {
            for amount: UInt32 in (i.isMultiple(of: 2) ? [0,100] : [100,0]) {
                let ms = try bench.dispatch(amount)
                if i < 5 { continue }
                if amount == 0 { off.append(ms) } else { on.append(ms) }
            }
        }
        print(String(format: "1080p GPU median copy %.3f ms, contact %.3f ms, paired delta %.3f ms",
                     off.sorted()[10], on.sorted()[10], zip(on, off).map(-).sorted()[10]))
    }
}
