import Foundation

func check(_ ok: Bool, _ message: String) throws {
    if !ok { throw Failure(message) }
}

func quality(_ frame: Frame, truth: Frame) throws {
    try check(frame.name == truth.name, "Mismatched size")
    var error = [0.0,0.0], samples = [0,0]
    for (i, pixel) in frame.pixels.enumerated() {
        let area = i / frame.width < 24 ? 0 : 1
        for c in 0..<3 {
            let delta = Double(pixel[c])-Double(truth.pixels[i][c])
            error[area] += delta*delta
            samples[area] += 1
        }
    }
    print(String(format: "HUD RMS %.3f, scene PSNR %.3f dB",
                 sqrt(error[0]/Double(samples[0])), 10*log10(65025*Double(samples[1])/error[1])))
}

func testScale(_ pipe: Pipeline) throws {
    try testReference(pipe)
    // Odd input sizes, with a fixed HUD and a sharp reference at output size.
    let w = 257, h = 145
    for smooth in [false,true] {
        let truth = Frame.pan(2, width: w*2, height: h*2).1
        var pixels = [Pixel]()
        for j in 0..<h {
            for i in 0..<w {
                let index = 4*j*w + i*2
                var color = truth.pixels[index]
                if smooth {
                    for c in 0..<3 {
                        let upper = Int(color[c]) + Int(truth.pixels[index+1][c])
                        let lower = Int(truth.pixels[index+w*2][c]) + Int(truth.pixels[index+w*2+1][c])
                        color[c] = UInt8((upper+lower+2)/4)
                    }
                }
                pixels.append(color)
            }
        }
        let image = Frame(width: w, height: h, pixels: pixels)
        let test = try Renderer(pipe: pipe, image: image)
        var previous: Frame?
        for method in test.choices {
            let output = try test.render(method)
            try check(output.pixels != previous?.pixels, "Indistinguishable scaler")
            previous = output
            print(smooth ? "box" : "point", method.rawValue, terminator: " ")
            try quality(output, truth: truth)
        }
        do {
            _ = try test.shaded()
            throw Failure("NNAO accepted an unpaired image.")
        } catch let error as Failure where error.errorDescription?.contains("paired") == true {}
        let replay = try test.render(.aa)
        try check(replay.pixels == previous?.pixels, "Replay mismatch")
    }
}

func testReference(_ pipe: Pipeline) throws {
    // Independent evaluation of the source GLSL with scalar, double precision
    // arithmetic. Sample both clamped corners and all four subpixel phases.
    var pixels = [Pixel]()
    for y in 0..<9 {
        for x in 0..<11 {
            pixels.append(Pixel(UInt8((x*29+y*17)%256), UInt8((x*x+8*y)%256), UInt8((13*y*y+x)%256), 255))
        }
    }
    let test = try Renderer(pipe: pipe, image: Frame(width: 11, height: 9, pixels: pixels))
    let indices = [0, 186, 187, 208, 209, 395]
    let standard = [[0,0,0], [216,67,204], [224,66,198], [225,72,193], [225,78,195], [173,167,77]]
    let aa = [[0,0,0], [203,54,191], [216,58,191], [213,60,181], [217,70,187], [173,167,77]]
    for (model, expected) in [(Scaler.standard,standard), (.aa,aa)] {
        let rendered = try test.render(model)
        for (i, rgb) in zip(indices, expected) {
            for c in 0..<3 {
                try check(abs(Int(rendered.pixels[i][c])-rgb[c]) <= 1, "GLSL reference mismatch")
            }
        }
        var previous: Frame?
        for step in 0..<4 {
            let input = Frame.pan(step, width: 130, height: 74).0
            let output = try Renderer(pipe: pipe, image: input).render(model)
            if let last = previous {
                // Fixed HUD stays stationary. Omit the 3-pixel receptive
                // field across its boundary and shift only the scene.
                for y in 0..<output.height where y < 40 || y >= 56 {
                    let start = y*output.width + 12
                    for x in start..<(start+232) {
                        let shift = y < 40 ? 0 : 2
                        try check(output.pixels[x] == last.pixels[x+shift], "Pan alignment mismatch at row \(y)")
                    }
                }
            }
            previous = output
        }
    }
    print("Anime4K scalar references and integer pan alignment passed.")
}

func testOcclusion(_ pipe: Pipeline) throws {
    let scene = try Renderer(pipe: pipe)
    let original = try pipe.read(scene.color)
    let output = try scene.shaded()
    var changed = 0, maximum = 0, total = 0
    for i in original.pixels.indices {
        let a = original.pixels[i], b = output.pixels[i]
        try check(a.w == b.w, "Opacity changed")
        for c in 0..<3 {
            let diff = Int(a[c])-Int(b[c])
            try check(diff >= 0 && diff <= 115, "Unbounded shadow")
            maximum = max(maximum, diff)
            total += diff
        }
        if a != b { changed += 1 }
    }
    print("NNAO changed", changed, "of", output.pixels.count, "max", maximum,
          "mean RGB loss", Double(total)/Double(output.pixels.count*3))
    try check(changed > 0 && changed < output.pixels.count && maximum > 8, "No selective occlusion")
    let start = try scene.render(.aa)
    let shadow = try scene.render(.aa, ao: true)
    let end = try scene.render(.aa)
    try check(start.pixels != shadow.pixels && start.pixels == end.pixels, "NNAO toggle failed")
}

func timings(_ renderer: Renderer) throws {
    print("Input \(renderer.width)x\(renderer.height), output \(2*renderer.width)x\(2*renderer.height)")
    for ao in renderer.hasGeometry ? [false,true] : [false] {
        for method in renderer.choices {
            for _ in 0..<5 { _ = try renderer.draw(method, ao: ao) }
            var times = [Double]()
            for _ in 0..<41 { times.append(try renderer.draw(method, ao: ao)) }
            times.sort()
            try check(times[0] > 0, "No GPU timestamps")
            print(method.rawValue, ao ? "+ NNAO" : "alone",
                  String(format: "median %.3f p95 %.3f ms GPU", times[20], times[38]))
        }
    }
}
