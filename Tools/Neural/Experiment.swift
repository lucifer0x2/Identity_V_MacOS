import Foundation

func maxChannelChange(_ a: Frame, _ b: Frame) -> Int {
    var maximum = 0
    for i in a.pixels.indices {
        for c in 0..<3 {
            maximum = max(maximum, abs(Int(a.pixels[i][c]) - Int(b.pixels[i][c])))
        }
    }
    return maximum
}

func validate(_ input: Frame, _ output: Frame) throws {
    let maxChange = maxChannelChange(input, output)
    var changed = 0, sum = 0
    for i in input.pixels.indices {
        let x = i % input.width, y = i / input.width
        let a = input.pixels[i], b = output.pixels[i]
        let edge = x < 2 || y < 2 || x >= input.width-2 || y >= input.height-2
        guard a.w == b.w, (!edge && a.w == 255) || a == b, maxChange <= 12 else {
            throw Failure("Alpha, border or 12-level bound failed.")
        }
        if a != b { changed += 1 }
        for c in 0..<3 { sum += abs(Int(a[c]) - Int(b[c])) }
    }
    print("RGB changed pixels", changed, "mean absolute change", Double(sum)/Double(input.pixels.count*3),
          "max", maxChange)
}

func testPan(root: URL, rings: Bool) throws {
    let (base, _) = Frame.pan(0)
    let engine = try MetalDetail(frame: base, root: root)
    var previous: Frame?
    var before = 0.0, baseline = 0.0, after = 0.0, count = 0
    for step in 0..<8 {
        let (input, truth) = Frame.pan(step, rings: rings)
        let output = try engine.render(input)
        let w = input.width
        // Compare a four-neighbor unsharp mask through the same Metal guards.
        let luma = input.luma
        var unsharp = [Float](repeating: 0, count: luma.count)
        for i in w..<(luma.count-w) where i % w > 0 && i % w < w-1 {
            let sum = luma[i-1] + luma[i+1] + luma[i-w] + luma[i+w]
            unsharp[i] = 0.68 * (luma[i] - 0.25 * sum)
        }
        let control = try engine.render(input, delta: unsharp)
        guard input.pixels.prefix(w*24) == output.pixels.prefix(w*24) else {
            throw Failure("Changed synthetic HUD.")
        }
        for y in 26..<(input.height-3) {
            for x in 3..<(w-4) {
                let i = y*w+x
                if let last = previous, last.pixels[i+1] != output.pixels[i] {
                    throw Failure("Inconsistent pan at \(x),\(y).")
                }
                for c in 0..<3 {
                    let target = Double(truth.pixels[i][c])
                    let a = Double(input.pixels[i][c])-target, b = Double(output.pixels[i][c])-target
                    before += a*a
                    after += b*b
                    let other = Double(control.pixels[i][c])-target
                    baseline += other*other
                    count += 1
                }
            }
        }
        previous = output
    }
    let peak = 255.0*255.0*Double(count)
    print(rings ? "Rings" : "Texture",
          String(format: "8-frame pan PSNR input %.3f, unsharp %.3f, CNN %.3f dB, HUD and aligned pixels exact",
                 10*log10(peak/before), 10*log10(peak/baseline), 10*log10(peak/after)))
    guard after < before else { throw Failure("Reconstruction error increased.") }
    var flat = base
    flat.pixels = Array(repeating: Pixel(96, 112, 148, 255), count: base.pixels.count)
    flat.pixels[base.width*60+60] = Pixel(80, 70, 60, 128)
    let replay = try engine.render(base)
    guard try engine.render(flat).pixels == flat.pixels,
          try engine.render(base).pixels == replay.pixels else {
        throw Failure("Flat, transparent or repeated frame check failed.")
    }
}

@main
enum Experiment {
    @MainActor static func main() async {
        do {
            let args = CommandLine.arguments
            guard args.count >= 3 else { throw Failure("Missing work directory or mode.") }
            let root = URL(fileURLWithPath: args[1], isDirectory: true)
            let mode = args[2]
            let image = try args.count > 3 ? Frame.load(URL(fileURLWithPath: args[3])) : nil
            if mode == "--preview" {
                try preview(root: root, input: image)
                return
            }
            try testPan(root: root, rings: false)
            try testPan(root: root, rings: true)
            let iterations = mode == "--test" ? 0 : 41
            try await benchmark(root: root, frame: Frame.pan(0).0, iterations: iterations)
            if iterations > 0 {
                try await benchmark(root: root, frame: Frame.pan(0, width: 1512, height: 949).0, iterations: iterations)
                if let image { try await benchmark(root: root, frame: image, iterations: iterations) }
            }
        } catch {
            FileHandle.standardError.write(Data(("Neural trial failed: " + error.localizedDescription + "\n").utf8))
            exit(1)
        }
    }
}
