import Foundation
import Metal

final class MetalDetail {
    private let queue: MTLCommandQueue
    private let predict: MTLComputePipelineState, compose: MTLComputePipelineState
    private let params: MTLBuffer, luma: MTLBuffer, residual: MTLBuffer, source: MTLBuffer, result: MTLBuffer
    private let grid: MTLSize
    private let count: Int

    init(frame: Frame, root: URL) throws {
        guard let gpu = MTLCreateSystemDefaultDevice(), let commands = gpu.makeCommandQueue() else {
            throw Failure("Metal is unavailable.")
        }
        queue = commands
        let code = try String(contentsOfFile: "Tools/Neural/Detail.metal", encoding: .utf8)
        let lib = try gpu.makeLibrary(source: code, options: nil)
        func pipeline(_ name: String) throws -> MTLComputePipelineState {
            guard let fn = lib.makeFunction(name: name) else { throw Failure("Missing Metal kernel.") }
            return try gpu.makeComputePipelineState(function: fn)
        }
        predict = try pipeline("predict")
        compose = try pipeline("compose")
        let data = try Data(contentsOf: root.appendingPathComponent("weights.json"))
        let weights = try JSONDecoder().decode([Float].self, from: data)
        guard weights.count == 216, weights.allSatisfy({ $0.isFinite }),
              let buffer = gpu.makeBuffer(bytes: weights, length: 216*4, options: .storageModeShared) else {
            throw Failure("Invalid neural weights.")
        }
        params = buffer
        grid = MTLSize(width: frame.width, height: frame.height, depth: 1)
        count = frame.pixels.count
        func allocate() throws -> MTLBuffer {
            guard let b = gpu.makeBuffer(length: frame.pixels.count*4, options: .storageModeShared) else {
                throw Failure("Insufficient GPU memory.")
            }
            return b
        }
        luma = try allocate()
        residual = try allocate()
        source = try allocate()
        result = try allocate()
    }

    private func run(_ stages: [(MTLComputePipelineState, [MTLBuffer])]) throws {
        guard let cmd = queue.makeCommandBuffer() else { throw Failure("No Metal command buffer.") }
        for (pipeline, buffers) in stages {
            guard let encoder = cmd.makeComputeCommandEncoder() else { throw Failure("No Metal encoder.") }
            encoder.setComputePipelineState(pipeline)
            for (i, b) in buffers.enumerated() { encoder.setBuffer(b, offset: 0, index: i) }
            var size = SIMD2<UInt32>(UInt32(grid.width), UInt32(grid.height))
            encoder.setBytes(&size, length: 8, index: 3)
            encoder.dispatchThreads(grid, threadsPerThreadgroup: MTLSize(width: 16, height: 8, depth: 1))
            encoder.endEncoding()
        }
        cmd.commit()
        cmd.waitUntilCompleted()
        if let error = cmd.error { throw error }
    }

    func infer(_ values: [Float]) throws -> [Float] {
        precondition(values.count == count)
        luma.contents().copyMemory(from: values, byteCount: count*4)
        try run([(predict, [luma, params, residual])])
        return Array(UnsafeBufferPointer(start: residual.contents().assumingMemoryBound(to: Float.self), count: count))
    }

    func render(_ frame: Frame, delta: [Float]? = nil) throws -> Frame {
        precondition(frame.width == grid.width && frame.height == grid.height)
        source.contents().copyMemory(from: frame.pixels, byteCount: count*4)
        let finish = (compose, [source, residual, result])
        if let delta {
            precondition(delta.count == count)
            residual.contents().copyMemory(from: delta, byteCount: count*4)
            try run([finish])
        } else {
            luma.contents().copyMemory(from: frame.luma, byteCount: count*4)
            try run([(predict, [luma, params, residual]), finish])
        }
        let pixels = result.contents().assumingMemoryBound(to: Pixel.self)
        return Frame(width: grid.width, height: grid.height, pixels: Array(UnsafeBufferPointer(start: pixels, count: count)))
    }
}
