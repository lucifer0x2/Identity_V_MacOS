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
    var effective = "Waiting for frames · Check the client log if this persists."

    var summary: String {
        "\(mode.rawValue.uppercased()) \(strength)% · \(split ? "OFF left" : "Full frame")"
    }

    mutating func readReport(_ bytes: [UInt8]) {
        let seconds = bytes[4..<8].withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) }
        let age = Date().timeIntervalSince1970 - Double(seconds)
        let reasons = ["", "HDR", "MSAA", "size mismatch", "format", "invalid control", "zero strength"]
        let reason = Int(bytes[11] & 127)
        guard (-1...3).contains(age), bytes[8] <= 2, bytes[9] <= 100,
              bytes[10] <= 1, reason < reasons.count else { return }
        let width = Int(bytes[12]) + 256 * Int(bytes[13])
        let height = Int(bytes[14]) + 256 * Int(bytes[15])
        let scale = bytes[11] >= 128 ? "MetalFX spatial" : "Direct"
        let mode = NativeMode.allCases[Int(bytes[8])].rawValue.uppercased()
        let effect = bytes[8] == 0 ? "OFF" : "\(mode) \(bytes[9])%\(bytes[10] == 1 ? " right" : "")"
        effective = "Active · \(effect) · \(scale) \(width)×\(height)"
        if reason != 0 { effective += " · " + reasons[reason] }
    }
}

struct NativeRender {
    let local: Local
    let comparison: Bool

    init(_ local: Local, runtime: Runtime) throws {
        guard local.loadingBay, runtime.nativeControl else {
            throw Problem("Native controls require the experimental Loading Bay runtime.")
        }
        self.local = local
        comparison = runtime.nativeComparison
    }

    func current() throws -> NativeMode {
        try settings().mode
    }

    func select(_ mode: NativeMode?, strength: Int? = nil, split: Bool? = nil) throws {
        guard comparison || (strength == nil && split == nil) else {
            throw Problem("Strength and split view require the SUPER v2 trial.")
        }
        guard (0...100).contains(strength ?? 100) else { throw Problem("Use a strength from 0 to 100.") }
        _ = try access(mode, strength, split)
    }

    func settings() throws -> NativeSettings { try access(nil, nil, nil) }

    // Serialize host edits. DXMT reads one aligned request and owns the report area.
    private func access(_ requested: NativeMode?, _ strength: Int?, _ split: Bool?) throws -> NativeSettings {
        let mapping = local.prefix.appendingPathComponent("dosdevices/c:")
        guard local.drive.resolvingSymlinksInPath().path == local.drive.path,
              mapping.resolvingSymlinksInPath().path == local.drive.path else {
            throw Problem("Run checks to prepare the private C: drive first.")
        }
        let file = local.drive.appendingPathComponent(comparison ? "idv-render-v2.bin" : "idv-render-v1.bin")
        let size = comparison ? 16 : 1
        let flags = O_RDWR | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK
        var fd = open(file.path, flags | O_CREAT | O_EXCL, 0o600)
        let created = fd >= 0
        if !created && errno == EEXIST { fd = open(file.path, flags) }
        guard fd >= 0 else { throw Problem("Cannot open the render control.") }
        defer { close(fd) }
        var info = stat()
        guard flock(fd, LOCK_EX | LOCK_NB) == 0, fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG,
              info.st_nlink == 1, info.st_uid == geteuid(),
              created || info.st_size == size else {
            throw Problem("Unexpected render control file.")
        }
        var state = NativeSettings()
        var bytes = [UInt8](repeating: 0, count: size)
        if !created {
            guard pread(fd, &bytes, size, 0) == size else { throw Problem("Cannot read render settings.") }
            if comparison && bytes[3] == 2 && bytes[2] <= 1 && bytes[1] <= 100 && bytes[0] <= 2 {
                state.mode = NativeMode.allCases[Int(bytes[0])]
                state.strength = Int(bytes[1])
                state.split = bytes[2] == 1
                state.readReport(bytes)
            } else if !comparison, let mode = NativeMode.allCases.first(where: { $0.byte == bytes[0] }) {
                state.mode = mode
            } else if requested != .off {
                throw Problem("Invalid render mode. Select OFF to reset it.")
            }
        }
        if created || requested != nil || strength != nil || split != nil {
            state.mode = requested ?? state.mode
            state.strength = strength ?? state.strength
            state.split = split ?? state.split
            if comparison {
                bytes[0] = state.mode.byte - 48
                bytes[1] = UInt8(state.strength)
                bytes[2] = state.split ? 1 : 0
                bytes[3] = 2
            } else { bytes[0] = state.mode.byte }
            let count = created ? size : (comparison ? 4 : 1)
            guard pwrite(fd, bytes, count, 0) == count else {
                throw Problem("Could not update the native render mode.")
            }
        }
        return state
    }
}
