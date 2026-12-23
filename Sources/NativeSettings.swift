import Foundation

enum NativeMode: String, CaseIterable {
    case off, on, superMode = "super"

    var byte: UInt8 {
        switch self {
        case .off: 48
        case .on: 49
        case .superMode: 50
        }
    }
}

struct NativeSettings {
    var mode = NativeMode.off
    var strength = 100
    var split = false
    var ssao = false
    var graphics = false
    var detail = false
    var anime = 0
    var classic = false
    var shadowName: String { graphics && !classic ? "NNAO" : "SSAO" }
    static let scalers = ["Off", "Anime4K 3D", "Anime4K 3D AA"]
    private var contactResult: String?
    var contactReport: String {
        if !ssao { return "\(shadowName) · Off" }
        if mode != .superMode || strength == 0 { return "\(shadowName) · Needs SUPER and strength above 0%" }
        return contactResult ?? "\(shadowName) · Waiting for frames"
    }
    var effective = "Waiting for game frames · Live status appears during play."

    var summary: String {
        "\(mode.rawValue.uppercased()) \(strength)% · \(split ? "OFF left" : "Full frame")"
    }

    mutating func readReport(_ bytes: [UInt8], contact: Bool, supportsDetail: Bool) {
        let seconds = bytes[4..<8].withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) }
        let age = Date().timeIntervalSince1970 - Double(seconds)
        let reasons = ["", "HDR", "MSAA", "size mismatch", "format", "invalid control", "zero strength"]
        let reason = Int(bytes[11] & 127)
        guard (-1...3).contains(age), bytes[8] <= 2, bytes[9] <= 100,
              bytes[10] & 7 <= (contact ? 5 : 1),
              bytes[10] & 64 == 0 || (supportsDetail && bytes[8] == 2 && bytes[9] > 0 && reason == 0),
              bytes[10] & 128 == 0 || classic,
              (graphics ? [0, 8, 16, 32] : [0]).contains(Int(bytes[10] & 56)), reason < reasons.count else { return }
        let width = Int(bytes[12]) + 256 * Int(bytes[13])
        let height = Int(bytes[14]) + 256 * Int(bytes[15])
        var scale = bytes[11] >= 128 ? "MetalFX spatial" : "Direct"
        switch bytes[10] & 56 {
        case 8: scale = Self.scalers[1]
        case 16: scale = Self.scalers[2]
        case 32: scale += " (Anime4K skipped)"
        default: break
        }
        let mode = NativeMode.allCases[Int(bytes[8])].rawValue.uppercased()
        let effect = bytes[8] == 0 ? "OFF" : "\(mode) \(bytes[9])%\(bytes[10] & 1 == 1 ? " right" : "")"
        if contact && (bytes[10] & 128 != 0) == classic {
            switch bytes[10] & 6 {
            case 2: contactResult = "\(shadowName) · Active"
            case 4: contactResult = "\(shadowName) · No matching depth"
            default: contactResult = reason == 0 ? nil : "\(shadowName) · Bypassed"
            }
        }
        effective = "Active · \(effect) · \(scale) \(width)×\(height)"
        if bytes[10] & 64 != 0 { effective += " · Detail" }
        if reason != 0 { effective += " · " + reasons[reason] }
    }

    mutating func inheritComparison(from drive: URL) {
        let fd = open(drive.appendingPathComponent("idv-render-v2.bin").path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
        guard fd >= 0 else { return }
        defer { close(fd) }
        var info = stat()
        var bytes = [UInt8](repeating: 0, count: 4)
        guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG, info.st_size == 16,
              info.st_uid == geteuid(), info.st_nlink == 1, pread(fd, &bytes, 4, 0) == 4,
              bytes[3] == 2, bytes[0] <= 2, bytes[1] <= 100, bytes[2] <= 1 else { return }
        mode = NativeMode.allCases[Int(bytes[0])]
        strength = Int(bytes[1])
        split = bytes[2] == 1
    }
}
