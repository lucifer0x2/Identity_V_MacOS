import Metal
import MetalFX

enum Scaler: String, CaseIterable {
    case bilinear = "Bilinear"
    case fx = "MetalFX"
    case standard = "Anime4K 3D"
    case aa = "Anime4K 3D AA"
}

final class Renderer {
    let pipe: Pipeline
    let width: Int, height: Int
    let color, geometry, output: MTLTexture
    private let a, b, map, contact: MTLTexture
    private let camera: SIMD2<Float>
    private let fx: MTLFXSpatialScaler?
    let hasGeometry: Bool
    var choices: [Scaler] { Scaler.allCases.filter { $0 != .fx || fx != nil } }

    init(pipe: Pipeline, image: Frame? = nil, pair: Geometry? = nil,
         width w: Int = 768, height h: Int = 432) throws {
        self.pipe = pipe
        width = image?.width ?? w
        height = image?.height ?? h
        hasGeometry = image == nil || pair != nil
        camera = pair?.camera ?? SIMD2(Float(height)*0.96, 0.50)
        let spec = MTLFXSpatialScalerDescriptor()
        spec.inputWidth = width
        spec.inputHeight = height
        spec.outputWidth = width*2
        spec.outputHeight = height*2
        spec.colorTextureFormat = .rgba8Unorm
        spec.outputTextureFormat = .rgba8Unorm
        spec.colorProcessingMode = .perceptual
        let canScale = MTLFXSpatialScalerDescriptor.supportsDevice(pipe.gpu) && min(width,height) >= 64
        fx = canScale ? spec.makeSpatialScaler(device: pipe.gpu) : nil
        let usage = fx?.colorTextureUsage ?? []
        color = try pipe.texture(width, height, usage: usage, shared: image != nil)
        geometry = try pipe.texture(width, height, pair == nil ? .rgba16Float : .rgba32Float, shared: pair != nil)
        contact = try pipe.texture(width, height, usage: usage)
        map = try pipe.texture(width, height, .r16Float)
        a = try pipe.texture(width, height, .rgba16Float)
        b = try pipe.texture(width, height, .rgba16Float)
        output = try pipe.texture(width*2, height*2, usage: fx?.outputTextureUsage ?? [])
        if let image {
            if let pair {
                guard pair.samples.count == width*height else { throw Failure("Geometry size mismatch.") }
                pair.samples.withUnsafeBytes {
                    geometry.replace(region: MTLRegionMake2D(0,0,width,height), mipmapLevel: 0,
                                     withBytes: $0.baseAddress!, bytesPerRow: 16*width)
                }
            }
            image.pixels.withUnsafeBytes {
                color.replace(region: MTLRegionMake2D(0,0,width,height), mipmapLevel: 0,
                              withBytes: $0.baseAddress!, bytesPerRow: 4*width)
            }
        } else {
            let cmd = try pipe.begin()
            try pipe.encode(cmd, "courtyard", [color, geometry], camera)
            try pipe.finish(cmd)
        }
    }

    private func shadows(_ cmd: MTLCommandBuffer) throws {
        guard hasGeometry else { throw Failure("NNAO needs paired view normals and linear depth.") }
        try pipe.encode(cmd, "occlusion", [geometry, map], camera, weights: "ao")
        try pipe.encode(cmd, "shade", [color, geometry, map, contact], camera)
    }

    func shaded() throws -> Frame {
        let cmd = try pipe.begin()
        try shadows(cmd)
        try pipe.finish(cmd)
        return try pipe.read(contact)
    }

    // One path per frame. NNAO is applied at the original resolution.
    func draw(_ model: Scaler, ao: Bool) throws -> Double {
        let cmd = try pipe.begin()
        if ao { try shadows(cmd) }
        let input = ao ? contact : color
        switch model {
        case .fx:
            guard let fx else { throw Failure("MetalFX spatial is unavailable for this image.") }
            fx.inputContentWidth = width
            fx.inputContentHeight = height
            fx.colorTexture = input
            fx.outputTexture = output
            fx.encode(commandBuffer: cmd)
        case .standard, .aa:
            let key = model == .aa ? "aa" : "standard"
            try pipe.encode(cmd, "convolution", [input, a], UInt32(0), weights: key)
            try pipe.encode(cmd, "convolution", [a, b], UInt32(1), weights: key)
            try pipe.encode(cmd, "convolution", [b, a], UInt32(2), weights: key)
            try pipe.encode(cmd, "upscale", [input, a, output], UInt32(1))
        case .bilinear:
            try pipe.encode(cmd, "upscale", [input, input, output], UInt32(0))
        }
        try pipe.finish(cmd)
        return (cmd.gpuEndTime - cmd.gpuStartTime)*1000
    }

    func render(_ model: Scaler, ao: Bool = false) throws -> Frame {
        _ = try draw(model, ao: ao)
        return try pipe.read(output)
    }
}
