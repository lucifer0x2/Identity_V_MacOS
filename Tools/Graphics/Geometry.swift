import CryptoKit
import Foundation
import simd

// One explicit companion for a decoded PNG. The digest catches mismatched
// frames. Pinhole camera with centered principal point and square pixels.
struct Geometry {
    let camera: SIMD2<Float>
    let samples: [SIMD4<Float>]

    init(url: URL, frame: Frame) throws {
        let metadata = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        guard metadata.isRegularFile == true, metadata.fileSize == 52 + 16*frame.pixels.count else {
            throw Failure("Unexpected geometry file or dimensions.")
        }
        try self.init(data: Data(contentsOf: url), frame: frame)
    }

    init(data: Data, frame: Frame) throws {
        let digest = frame.pixels.withUnsafeBytes { Data(SHA256.hash(data: Data($0))) }
        guard data.count == 52 + 16*frame.pixels.count,
              data.prefix(4) == Data("IDV1".utf8), data[20..<52] == digest else {
            throw Failure("Expected the paired geometry for this exact frame.")
        }
        func field<T>(_ offset: Int, _ type: T.Type) -> T {
            data.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: offset, as: type) }
        }
        let focal = field(12, Float.self), radius = field(16, Float.self)
        guard field(4, UInt32.self) == frame.width, field(8, UInt32.self) == frame.height,
              (1...65536).contains(focal), (0.001...1024).contains(radius) else {
            throw Failure("Invalid geometry dimensions or camera settings.")
        }
        camera = SIMD2(focal, radius)
        samples = try data.withUnsafeBytes { bytes in
            try (0..<frame.pixels.count).map { i in
                let p = bytes.loadUnaligned(fromByteOffset: 52+16*i, as: SIMD4<Float>.self)
                if p == .zero { return p }
                let n = SIMD3(p.x,p.y,p.z)
                guard (0.001...60000).contains(p.w), abs(simd_length(n)-1) < 0.002 else {
                    throw Failure("Invalid normal or linear depth.")
                }
                return p
            }
        }
    }
}

func testGeometry(_ pipe: Pipeline) throws {
    let image = Frame.pan(0, width: 97, height: 65).0
    let digest = image.pixels.withUnsafeBytes { Data(SHA256.hash(data: Data($0))) }
    var data = Data("IDV1".utf8)
    for value: UInt32 in [97,65,Float(80).bitPattern,Float(0.5).bitPattern] {
        withUnsafeBytes(of: value) { data.append(contentsOf: $0) }
    }
    data.append(digest)
    var flat = [SIMD4<Float>](repeating: SIMD4(0,0,1,3), count: image.pixels.count)
    flat[0] = .zero
    flat.withUnsafeBytes { data.append(contentsOf: $0) }
    let geometry = try Geometry(data: data, frame: image)
    let test = try Renderer(pipe: pipe, image: image, pair: geometry)
    let result = try test.shaded()
    try check(result.pixels == image.pixels, "Flat geometry received shadows.")
    for index in [0, 4, 20, 79] {
        var corrupt = data
        corrupt[index] ^= 0xff
        if (try? Geometry(data: corrupt, frame: image)) != nil {
            throw Failure("Invalid geometry was accepted.")
        }
    }
    print("Flat surface, missing sample, dimensions, color pairing and invalid normals passed.")
}
