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
    var shadowName: String { graphics ? "NNAO" : "SSAO" }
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
              (graphics ? [0, 8, 16, 32] : [0]).contains(Int(bytes[10] & 184)), reason < reasons.count else { return }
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
        if contact {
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
}

struct NativeRender {
    let local: Local
    let comparison: Bool
    let contact: Bool
    let graphics: Bool
    let supportsDetail: Bool
    private let defaultMode: NativeMode
    let depthNotice: String?

    init(_ local: Local, runtime: Runtime) throws {
        guard local.loadingBay, runtime.nativeControl else {
            throw Problem("Native controls require the experimental Loading Bay runtime.")
        }
        self.local = local
        comparison = runtime.nativeComparison
        contact = runtime.nativeSSAO
        graphics = runtime.nativeGraphics
        supportsDetail = runtime.nativeDetail
        defaultMode = local.gameRuntime?.path == runtime.root.path ? .superMode : .off
        depthNotice = !contact && comparison && runtime.defaults["DXMT_IDV_DEPTH"] == "flow"
            ? "Color only · Depth unverified" : nil
    }

    func current() throws -> NativeMode {
        try settings().mode
    }

    func select(_ mode: NativeMode?, strength: Int? = nil, split: Bool? = nil, ssao: Bool? = nil,
                anime: Int? = nil, detail: Bool? = nil) throws {
        guard supportsDetail || detail == nil else { throw Problem("Use the Detail trial for this filter.") }
        if let anime, !graphics || !NativeSettings.scalers.indices.contains(anime) {
            throw Problem("Use the Graphics trial and a supported Anime4K mode.")
        }
        guard contact || ssao == nil else { throw Problem("Use the SSAO trial for contact shadows.") }
        guard comparison || (strength == nil && split == nil) else {
            throw Problem("Strength and split view require the SUPER v2 trial.")
        }
        guard (0...100).contains(strength ?? 100) else { throw Problem("Use a strength from 0 to 100.") }
        _ = try access(mode, strength, split, ssao, anime, detail)
    }

    func settings() throws -> NativeSettings { try access(nil, nil, nil, nil, nil, nil) }

    // Serialize host edits. DXMT reads one aligned request and owns the report area.
    private func access(_ requested: NativeMode?, _ strength: Int?, _ split: Bool?,
                        _ ssao: Bool?, _ anime: Int?, _ detail: Bool?) throws -> NativeSettings {
        let mapping = local.prefix.appendingPathComponent("dosdevices/c:")
        guard local.drive.resolvingSymlinksInPath().path == local.drive.path,
              mapping.resolvingSymlinksInPath().path == local.drive.path else {
            throw Problem("Run checks to prepare the private C: drive first.")
        }
        let version: UInt8 = graphics ? 4 : contact ? 3 : (comparison ? 2 : 1)
        let file = local.drive.appendingPathComponent("idv-render-v\(version).bin")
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
        if created { state.mode = defaultMode }
        state.graphics = graphics
        var bytes = [UInt8](repeating: 0, count: size)
        if !created {
            guard pread(fd, &bytes, size, 0) == size else { throw Problem("Cannot read render settings.") }
            let flags = comparison ? bytes[2] & (supportsDetail ? 0xbf : 0xff) : 0
            if comparison && bytes[3] == version && flags <= (graphics ? 11 : contact ? 3 : 1) && bytes[1] <= 100 && bytes[0] <= 2 {
                state.mode = NativeMode.allCases[Int(bytes[0])]
                state.strength = Int(bytes[1])
                state.split = bytes[2] & 1 == 1
                state.anime = Int(flags >> 2)
                state.detail = bytes[2] & 64 != 0
                state.ssao = bytes[2] & 2 == 2
                state.readReport(bytes, contact: contact, supportsDetail: supportsDetail)
            } else if !comparison, let mode = NativeMode.allCases.first(where: { $0.byte == bytes[0] }) {
                state.mode = mode
            } else if requested != .off {
                throw Problem("Invalid render mode. Select OFF to reset it.")
            }
        }
        if created || requested != nil || strength != nil || split != nil || ssao != nil || anime != nil || detail != nil {
            state.mode = requested ?? state.mode
            state.strength = strength ?? state.strength
            state.split = split ?? state.split
            state.ssao = ssao ?? state.ssao
            state.anime = anime ?? state.anime
            state.detail = detail ?? state.detail
            if graphics && requested == nil && (ssao == true || (anime ?? 0) > 0 || detail == true) {
                state.mode = .superMode
                if state.strength == 0 { state.strength = 100 }
            }
            if comparison {
                bytes[0] = state.mode.byte - 48
                bytes[1] = UInt8(state.strength)
                bytes[2] = (state.split ? 1 : 0) | (state.ssao ? 2 : 0) | UInt8(state.anime << 2)
                if state.detail { bytes[2] |= 64 }
                bytes[3] = version
            } else { bytes[0] = state.mode.byte }
            let count = created ? size : (comparison ? 4 : 1)
            guard pwrite(fd, bytes, count, 0) == count else {
                throw Problem("Could not update the native render mode.")
            }
        }
        return state
    }
}
