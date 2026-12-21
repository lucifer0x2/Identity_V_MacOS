import Foundation

@main
enum Graphics {
    @MainActor static func main() {
        do {
            let args = CommandLine.arguments
            let pipe = try Pipeline(root: URL(fileURLWithPath: args[1], isDirectory: true))
            let png = try args.count > 3 ? Frame.load(URL(fileURLWithPath: args[3])) : nil
            let pair = try png.flatMap { image in
                try args.count > 4 ? Geometry(url: URL(fileURLWithPath: args[4]), frame: image) : nil
            }
            if args[2] == "--preview" {
                try showGraphics(pipe: pipe, image: png, pair: pair)
                return
            }
            try testScale(pipe)
            try testOcclusion(pipe)
            try testGeometry(pipe)
            if args[2] == "--benchmark" {
                try timings(Renderer(pipe: pipe, width: 1512, height: 949))
                if let png { try timings(Renderer(pipe: pipe, image: png, pair: pair)) }
            }
        } catch {
            FileHandle.standardError.write(Data(("Graphics trial failed: " + error.localizedDescription + "\n").utf8))
            exit(1)
        }
    }
}
