import Foundation
import Metal

// Run the same helper as the DXMT fragment shader on synthetic SDR textures.
@main
struct NativeMetalTests {
    static func main() throws {
        let preview = CommandLine.arguments.dropFirst().first == "--preview"
        if preview, let root = CommandLine.arguments.dropFirst(2).first {
            guard FileManager.default.changeCurrentDirectoryPath(root) else { throw Failure("Missing project") }
        }
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            print("SKIP Native Metal checks (no GPU)")
            return
        }
        let renderer = "../FineWine/scripts/identityv/render"
        let helper = try ["\(renderer)/Native.metal", "\(renderer)/Comparison.metal", "Tests/ComparisonProbe.metal"]
            .map { try String(contentsOfFile: $0, encoding: .utf8) }.joined(separator: "\n")
        let source = "#include <metal_stdlib>\nusing namespace metal;\n" + helper + """
        kernel void checkNative(texture2d<float> src [[texture(0)]],
                                texture2d<float, access::write> dst [[texture(1)]],
                                constant uint2 &state [[buffer(0)]],
                                uint2 p [[thread_position_in_grid]]) {
            float4 c = src.read(p);
            float3 result = idvCompare(src,p,c.rgb,state.x,state.y != 0);
            if (state.x == 10) result = idvDetail(src,p,c.rgb,.68f,0.f);
            if (state.x == 11) result = idvDetail(src,p,c.rgb,0.f,.26f);
            if (state.x == 12) result = idvGrade(c.rgb,state.y != 0);
            if (state.x == 13) result = fxaaProbe(src,p,c.rgb);
            if (state.x == 14) result = bloomProbe(src,p,c.rgb);
            dst.write(float4(result, c.a),p);
        }
        """
        let library = try device.makeLibrary(source: source, options: nil)
        let pipeline = try device.makeComputePipelineState(function: library.makeFunction(name: "checkNative")!)
        let width = 65, height = 32
        let region = MTLRegionMake2D(0, 0, width, height)
        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm,
                                                            width: width, height: height, mipmapped: false)
        desc.storageMode = .shared
        desc.usage = [.shaderRead, .shaderWrite]
        let input = device.makeTexture(descriptor: desc)!
        let output = device.makeTexture(descriptor: desc)!
        var pixels = [UInt8]()
        for i in 0..<(width * height) {
            let ramp = UInt8((i % width) * 255 / (width - 1))
            pixels.append(contentsOf: [ramp, ramp, ramp, UInt8(truncatingIfNeeded: i)])
        }
        input.replace(region: region, mipmapLevel: 0, withBytes: pixels, bytesPerRow: width*4)

        func run(_ mode: UInt32, _ linear: UInt32) throws -> [UInt8] {
            let buffer = queue.makeCommandBuffer()!
            let encoder = buffer.makeComputeCommandEncoder()!
            encoder.setComputePipelineState(pipeline)
            encoder.setTexture(input, index: 0)
            encoder.setTexture(output, index: 1)
            var state = SIMD2<UInt32>(mode, linear)
            encoder.setBytes(&state, length: 8, index: 0)
            encoder.dispatchThreads(MTLSize(width: width, height: height, depth: 1),
                                    threadsPerThreadgroup: MTLSize(width: 8, height: 8, depth: 1))
            encoder.endEncoding()
            buffer.commit()
            buffer.waitUntilCompleted()
            if let error = buffer.error { throw error }
            var bytes = pixels
            output.getBytes(&bytes, bytesPerRow: width*4, from: region, mipmapLevel: 0)
            for offset in stride(from: 0, to: bytes.count, by: 4) {
                precondition(bytes[offset+3] == pixels[offset+3])
                if mode != 13 && mode != 14 && (pixels[offset] == 0 || pixels[offset] == 255) {
                    precondition(bytes[offset] == pixels[offset])
                }
            }
            return bytes
        }

        for linear in [UInt32(0), 1] {
            let off = try run(0, linear)
            let on = try run(1, linear)
            let enhanced = try run(2, linear)
            let replay = try run(0, linear)
            let unknown = try run(99, linear)
            precondition(off == pixels && off == replay && off == unknown)
            precondition(off != on && on != enhanced && off != enhanced)
            let grade = try run(12, linear)
            for x in 1..<width { precondition(grade[x*4] >= grade[x*4-4]) }
        }
        // Dark, midtone, bright and colored fabric-like patterns, then thin HUD strokes.
        for i in 0..<(width * height) {
            let x = i % width, y = i / width
            let delta = ((x * 13 + y * 7) % 27) - 13
            let base = [28, 105, 222, 96][y/8]
            let white = x == 16 || x == 20 || x == y + 16 || y == 28 && (16...20).contains(x)
            let value = y >= 24 ? (white ? 255 : 0) : base + delta
            for c in 0..<3 {
                pixels[4*i+c] = UInt8(y < 24 ? value + c*5 : value)
            }
        }
        input.replace(region: region, mipmapLevel: 0, withBytes: pixels, bytesPerRow: width*4)
        for linear in [UInt32(0), 1] {
            let off = try run(0, linear)
            let on = try run(0x02006401, linear)
            let full = try run(0x02006402, linear)
            let half = try run(0x02003202, linear)
            let split = try run(0x02016402, linear)
            let replay = try run(0, linear)
            precondition(off == pixels && off == replay && on != full)
            for invalidOrZero: UInt32 in [0x02016400, 0x02010002, 0x02000001, 0x02016502, 0x02026402, 0x03006402] {
                let bypass = try run(invalidOrZero, linear)
                precondition(bypass == pixels)
            }
            for i in pixels.indices {
                let left = (i/4) % width < width/2
                precondition(split[i] == (left ? off[i] : full[i]))
                precondition(abs(2*Int(half[i]) - Int(off[i]) - Int(full[i])) <= 2)
            }
            if linear == 1 { continue }
            let hud = width*24*4
            func difference(_ a: [UInt8], _ b: [UInt8], _ start: Int, _ end: Int) -> Double {
                var total = 0
                for i in start..<end where i % 4 != 3 { total += abs(Int(a[i])-Int(b[i])) }
                return Double(total) / Double((end-start)/4*3)
            }
            for variant: UInt32 in [10,11,12,13,14,2,0x02006401,0x02006402] {
                let output = try run(variant, linear)
                let stroke = difference(output, off, hud, pixels.count)
                let surface = difference(output, off, 0, hud)
                print(String(format: "Variant %08x surface %.3f HUD %.3f", variant, surface, stroke))
                if variant == 13 || variant == 14 { precondition(stroke > 0) }
                else { precondition(stroke == 0 && surface > 0) }
            }
            let previous = try run(2, linear)
            let oldGap = difference(previous, on, 0, hud)
            let gap = difference(full, on, 0, hud)
            precondition(gap > oldGap)
            print(String(format: "ON to SUPER mean RGB difference %.3f -> %.3f", oldGap, gap))
        }
        let measurements = try checkDetail(width: width, height: height, original: pixels, run: run) { data in
            pixels = data
            input.replace(region: region, mipmapLevel: 0, withBytes: data, bytesPerRow: width*4)
        }
        // A one-pixel pan should translate the result exactly away from clamped borders.
        let still = try run(0x02006402, 0)
        let original = pixels
        for y in 0..<height {
            let start = y * width * 4
            let end = start + width * 4
            pixels.replaceSubrange(start+4..<end, with: original[start..<end-4])
            pixels.replaceSubrange(start..<start+4, with: original[end-4..<end])
        }
        input.replace(region: region, mipmapLevel: 0, withBytes: pixels, bytesPerRow: width*4)
        let moved = try run(0x02006402, 0)
        for y in 0..<height {
            let start = (y * width + 4) * 4
            let end = ((y + 1) * width - 3) * 4
            precondition(moved[start..<end] == still[start-4..<end-4])
        }
        print("Integer motion, split alignment, zero strength and interpolation passed.")
        print("Native Metal SDR modes, endpoints, alpha and OFF replay passed on \(device.name).")
        if preview { try showDetail(queue: queue, pipeline: pipeline, measurements: measurements) }
    }
}
