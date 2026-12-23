import Foundation
import Metal
import MetalFX

// A plane moving right eight pixels per frame. Supply exact backward motion
// and compare the interpolated scanline against the known four-pixel midpoint.
@main
struct Interpolation {
    static func main() throws {
        guard let device = MTLCreateSystemDefaultDevice(),
              MTLFXFrameInterpolatorDescriptor.supportsDevice(device) else {
            print("SKIP MetalFX interpolation unavailable")
            return
        }
        for (width, height) in [(1512, 949), (3024, 1898)] {
            try autoreleasepool { try measure(device, width, height) }
        }
    }

    static func measure(_ device: MTLDevice, _ w: Int, _ h: Int) throws {
        let desc = MTLFXFrameInterpolatorDescriptor()
        desc.inputWidth = w
        desc.inputHeight = h
        desc.outputWidth = w
        desc.outputHeight = h
        desc.colorTextureFormat = .rgba8Unorm
        desc.outputTextureFormat = .rgba8Unorm
        desc.depthTextureFormat = .depth32Float
        desc.motionTextureFormat = .rg16Float
        guard let fx = desc.makeFrameInterpolator(device: device), let queue = device.makeCommandQueue() else {
            throw NSError(domain: "MetalFX initialization", code: 1)
        }
        func texture(_ format: MTLPixelFormat, _ usage: MTLTextureUsage) -> MTLTexture {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: w, height: h, mipmapped: false)
            d.storageMode = .private
            d.usage = usage.union(.renderTarget)
            return device.makeTexture(descriptor: d)!
        }
        let color = (0...1).map { _ in texture(.rgba8Unorm, fx.colorTextureUsage) }
        let depth = texture(.depth32Float, fx.depthTextureUsage)
        let motion = texture(.rg16Float, fx.motionTextureUsage)
        let output = texture(.rgba8Unorm, fx.outputTextureUsage)
        fx.motionTexture = motion
        fx.depthTexture = depth
        fx.outputTexture = output
        fx.motionVectorScaleX = 1
        fx.motionVectorScaleY = 1
        fx.deltaTime = 1 / 60
        fx.nearPlane = 0.1
        fx.farPlane = 100
        fx.fieldOfView = 60
        fx.aspectRatio = Float(w) / Float(h)
        fx.isDepthReversed = false

        let row = device.makeBuffer(length: w * 4, options: .storageModeShared)!
        func intensity(_ x: Int) -> UInt8 { (x & 63) < 32 ? 215 : 40 }
        func fill(_ index: Int) throws {
            let pass = MTLRenderPassDescriptor()
            pass.depthAttachment.texture = depth
            pass.depthAttachment.clearDepth = 0.5
            pass.depthAttachment.loadAction = .clear
            pass.depthAttachment.storeAction = .store
            pass.colorAttachments[0].texture = motion
            pass.colorAttachments[0].clearColor = MTLClearColorMake(-8, 0, 0, 0)
            pass.colorAttachments[0].loadAction = .clear
            pass.colorAttachments[0].storeAction = .store
            let cb = queue.makeCommandBuffer()!
            cb.makeRenderCommandEncoder(descriptor: pass)!.endEncoding()
            let pixels = row.contents().bindMemory(to: UInt32.self, capacity: w)
            for x in 0..<w { pixels[x] = 0xff000000 | UInt32(intensity(x - 8 * index)) * 0x010101 }
            let blit = cb.makeBlitCommandEncoder()!
            for y in 0..<h {
                blit.copy(from: row, sourceOffset: 0, sourceBytesPerRow: w * 4, sourceBytesPerImage: w * 4,
                          sourceSize: MTLSize(width: w, height: 1, depth: 1), to: color[index % 2],
                          destinationSlice: 0, destinationLevel: 0, destinationOrigin: MTLOrigin(x: 0, y: y, z: 0))
            }
            blit.endEncoding()
            cb.commit()
            cb.waitUntilCompleted()
            if let error = cb.error { throw error }
        }

        try fill(0)
        var times: [Double] = []
        for i in 1...36 {
            try autoreleasepool {
                try fill(i)
                fx.prevColorTexture = color[(i - 1) % 2]
                fx.colorTexture = color[i % 2]
                fx.shouldResetHistory = i == 1
                let cb = queue.makeCommandBuffer()!
                fx.encode(commandBuffer: cb)
                cb.commit()
                cb.waitUntilCompleted()
                if let error = cb.error { throw error }
                if i > 6 { times.append((cb.gpuEndTime - cb.gpuStartTime) * 1000) }
            }
        }
        let read = queue.makeCommandBuffer()!
        let blit = read.makeBlitCommandEncoder()!
        blit.copy(from: output, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(x: 0, y: h/2, z: 0),
                  sourceSize: MTLSize(width: w, height: 1, depth: 1), to: row, destinationOffset: 0,
                  destinationBytesPerRow: w * 4, destinationBytesPerImage: w * 4)
        blit.endEncoding()
        read.commit()
        read.waitUntilCompleted()
        if let error = read.error { throw error }
        let bytes = row.contents().bindMemory(to: UInt8.self, capacity: w * 4)
        func mae(_ shift: Int) -> Double {
            var sum = 0
            for x in 64..<(w-64) { sum += abs(Int(bytes[4*x]) - Int(intensity(x - 8*36 + shift))) }
            return Double(sum) / Double(w - 128)
        }
        times.sort()
        print("\(w)x\(h) GPU ms median \((times[14]+times[15])/2), max \(times.last!)")
        print("Mean absolute error in 8-bit levels vs previous \(mae(8)), midpoint \(mae(4)), current \(mae(0))")
        guard mae(4) < min(mae(8), mae(0)) else { throw NSError(domain: "Midpoint check", code: 2) }
    }
}
