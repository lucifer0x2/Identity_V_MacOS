import Foundation

struct Frames {
    let intervals: [Double]

    init(log: String) throws {
        var values = [Double]()
        for line in log.split(separator: "\n") {
            guard let tag = line.range(of: "metal-HUD:") else { continue }
            let fields = line[tag.upperBound...].split(separator: ",", omittingEmptySubsequences: false)
            guard fields.count >= 5, fields.count % 2 == 1,
                  Int(fields[0].trimmingCharacters(in: .whitespaces)) != nil else { continue }
            for i in stride(from: 3, to: fields.count, by: 2) {
                if let ms = Double(fields[i].trimmingCharacters(in: .whitespaces)), ms.isFinite, ms > 0 {
                    values.append(ms)
                }
            }
        }
        guard !values.isEmpty else {
            throw Problem("No Metal intervals. Export the game's metal-HUD lines from Console in milliseconds.")
        }
        intervals = values.sorted()
    }

    var p99: Double { intervals[Int(ceil(Double(intervals.count) * 0.99)) - 1] }
    var medianFPS: Double {
        let n = intervals.count
        return 2000 / (intervals[n / 2] + intervals[(n - 1) / 2])
    }
    var summary: String {
        String(format: "%d intervals   •   %.1f median FPS   •   %.2f ms p99   •   %d above 33.3 ms",
               intervals.count, medianFPS, p99, intervals.filter { $0 > 33.3 }.count)
    }
}
