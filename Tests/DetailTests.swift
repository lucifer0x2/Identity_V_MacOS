import Foundation

extension NativeMetalTests {
    static func checkDetail(width: Int, height: Int, original: [UInt8],
                            run: (UInt32, UInt32) throws -> [UInt8], upload: ([UInt8]) -> Void) throws -> [String] {
        var measurements = [String]()
        defer { upload(original) }
        for linear: UInt32 in [0, 1] {
            let old = try run(0x02006402, linear)
            for flags: UInt32 in [0x02040000, 0x02060000] {
                let full = try run(flags | 0x6402, linear)
                let half = try run(flags | 0x3202, linear)
                let split = try run(flags | 0x16402, linear)
                let zero = try run(flags | 2, linear)
                let invalid = try run(flags | 0x6401, linear)
                let replay = try run(0x02006402, linear)
                precondition(zero == original && invalid == original && replay == old && full != old)
                precondition(full[(24*width*4)...] == original[(24*width*4)...])
                for i in original.indices {
                    let left = (i/4) % width < width/2
                    precondition(split[i] == (left ? original[i] : full[i]))
                    precondition(abs(2*Int(half[i]) - Int(original[i]) - Int(full[i])) <= 2)
                }
            }
        }
        // Low contrast waves at two resolutions. Measure amplitude relative
        // to the old SUPER instead of rewarding a global brightness shift.
        for scale in [1, 2] {
            let state: UInt32 = scale == 1 ? 0x02046402 : 0x02066402
            let radius = 8 * scale
            for base in [38, 115, 205] {
                func wave(_ phase: Int) -> [UInt8] {
                    var pixels = original
                    for i in 0..<(width * height) {
                        let x = i % width - phase
                        let v = base + Int((12 * cos(Double(x) * .pi / Double(5*scale))).rounded())
                        for c in 0..<3 { pixels[i*4+c] = UInt8(v) }
                    }
                    return pixels
                }
                upload(wave(0))
                let old = try run(0x02006402, 0)
                let full = try run(state, 0)
                upload(wave(1))
                let moved = try run(state, 0)
                let span = (radius+1)..<(width-radius)
                for x in span {
                    precondition(moved[4*x] == full[4*x-4])
                    precondition(moved[4*x] > 0 && moved[4*x] < 255)
                }
                func amplitude(_ data: [UInt8]) -> Int {
                    let values = span.map { Int(data[4*$0]) }
                    return values.max()! - values.min()!
                }
                let row = "\(scale)× gray \(base)   \(amplitude(old)) → \(amplitude(full))"
                measurements.append(row)
                print("Peak-to-peak", row)
                precondition(amplitude(full) > amplitude(old))
            }
        }
        print("Detail split, pan, HUD, interpolation, bypass and old SUPER replay passed.")
        return measurements
    }
}
