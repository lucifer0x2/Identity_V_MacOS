import Foundation
import Metal

// Run the same helper as the DXMT fragment shader on synthetic SDR textures.
@main
struct NativeMetalTests {
    static func main() throws {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            print("SKIP Native Metal checks (no GPU)")
            return
        }
        let helper = try String(contentsOfFile: "Tools/Render/Native.metal", encoding: .utf8)
        let source = "#include <metal_stdlib>\nusing namespace metal;\n" + helper + """
        kernel void checkNative(texture2d<float> src [[texture(0)]],
                                texture2d<float, access::write> dst [[texture(1)]],
                                constant uint2 &state [[buffer(0)]],
                                uint2 p [[thread_position_in_grid]]) {
            float4 c = src.read(p);
            dst.write(float4(idvNative(src,p,c.rgb,state.x,state.y != 0), c.a),p);
        }
        """
        let library = try device.makeLibrary(source: source, options: nil)
        let pipeline = try device.makeComputePipelineState(function: library.makeFunction(name: "checkNative")!)
        let width = 32, height = 8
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
            pixels.append(contentsOf: [ramp, ramp, ramp, UInt8(i)])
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
                if pixels[offset] == 0 || pixels[offset] == 255 {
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
        }
        print("Native Metal SDR modes, endpoints, alpha and OFF replay passed on \(device.name).")
    }
}
