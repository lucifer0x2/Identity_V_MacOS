import Foundation
import Metal

final class Pipeline {
    let gpu: MTLDevice
    let queue: MTLCommandQueue
    private var functions: [String: MTLComputePipelineState] = [:]
    private var weights: [String: MTLBuffer] = [:]

    init(root: URL) throws {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            throw Failure("Metal is unavailable.")
        }
        gpu = device
        self.queue = queue
        let renderer = "../FineWine/scripts/identityv/render"
        let code = try ["\(renderer)/Anime.metal", "Tools/Graphics/Scene.metal", "\(renderer)/Occlusion.metal"]
            .map { try String(contentsOfFile: $0, encoding: .utf8) }.joined(separator: "\n")
        let lib = try device.makeLibrary(source: "#include <metal_stdlib>\nusing namespace metal;\n" + code, options: nil)
        for name in ["convolution", "upscale", "occlusion", "shade", "courtyard"] {
            guard let fn = lib.makeFunction(name: name) else { throw Failure("Missing kernel " + name) }
            functions[name] = try device.makeComputePipelineState(function: fn)
        }
        for (key, size) in [("aa", 2352), ("standard", 2352), ("ao", (16*81 + 18)*16)] {
            let data = try Data(contentsOf: root.appendingPathComponent(key + ".bin"))
            guard data.count == size, let b = device.makeBuffer(length: size, options: .storageModeShared) else {
                throw Failure("Invalid filter data.")
            }
            data.copyBytes(to: b.contents().assumingMemoryBound(to: UInt8.self), count: size)
            weights[key] = b
        }
    }

    func texture(_ width: Int, _ height: Int, _ format: MTLPixelFormat = .rgba8Unorm,
                 usage: MTLTextureUsage = [], shared: Bool = false) throws -> MTLTexture {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: width,
                                                                  height: height, mipmapped: false)
        descriptor.usage = usage.union([.shaderRead, .shaderWrite])
        descriptor.storageMode = shared ? .shared : .private
        guard let texture = gpu.makeTexture(descriptor: descriptor) else { throw Failure("Texture allocation failed.") }
        return texture
    }

    func begin() throws -> MTLCommandBuffer {
        guard let command = queue.makeCommandBuffer() else { throw Failure("Metal queue is unavailable.") }
        return command
    }

    func finish(_ command: MTLCommandBuffer) throws {
        command.commit()
        command.waitUntilCompleted()
        if let error = command.error { throw error }
    }

    func encode<T>(_ command: MTLCommandBuffer, _ name: String, _ textures: [MTLTexture],
                   _ parameter: T, weights key: String? = nil) throws {
        guard let pass = command.makeComputeCommandEncoder(), let state = functions[name],
              let target = textures.last else { throw Failure("Failed to encode " + name) }
        pass.setComputePipelineState(state)
        for (index, texture) in textures.enumerated() { pass.setTexture(texture, index: index) }
        if let key {
            guard let buffer = weights[key] else { throw Failure("Unknown filter.") }
            pass.setBuffer(buffer, offset: 0, index: 0)
        }
        withUnsafeBytes(of: parameter) { pass.setBytes($0.baseAddress!, length: $0.count, index: 1) }
        pass.dispatchThreads(.init(width: target.width, height: target.height, depth: 1),
                             threadsPerThreadgroup: .init(width: 16, height: 8, depth: 1))
        pass.endEncoding()
    }

    func read(_ texture: MTLTexture) throws -> Frame {
        let w = texture.width, h = texture.height
        let shared = try self.texture(w, h, shared: true)
        let command = try begin()
        guard let copy = command.makeBlitCommandEncoder() else { throw Failure("No readback encoder.") }
        copy.copy(from: texture, to: shared)
        copy.endEncoding()
        try finish(command)
        var pixels = [Pixel](repeating: .zero, count: w*h)
        pixels.withUnsafeMutableBytes {
            shared.getBytes($0.baseAddress!, bytesPerRow: 4*w, from: MTLRegionMake2D(0,0,w,h), mipmapLevel: 0)
        }
        return Frame(width: w, height: h, pixels: pixels)
    }
}
