import Foundation

struct NativeRender {
    let local: Local
    let comparison: Bool
    let contact: Bool
    let graphics: Bool
    let supportsDetail: Bool
    let shadowSelection: Bool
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
        shadowSelection = runtime.shadowSelection
        defaultMode = local.gameRuntime?.path == runtime.root.path ? .superMode : .off
        depthNotice = !contact && comparison && runtime.defaults["DXMT_IDV_DEPTH"] == "flow"
            ? "Color only · Depth unverified" : nil
    }

    func current() throws -> NativeMode {
        try settings().mode
    }

    func select(_ mode: NativeMode?, strength: Int? = nil, split: Bool? = nil, ssao: Bool? = nil,
                anime: Int? = nil, detail: Bool? = nil, classic: Bool = false) throws {
        guard !classic || shadowSelection else { throw Problem("This runtime cannot switch shadow methods.") }
        guard supportsDetail || detail == nil else { throw Problem("Use the Detail trial for this filter.") }
        if let anime, !graphics || !NativeSettings.scalers.indices.contains(anime) {
            throw Problem("Use the Graphics trial and a supported Anime4K mode.")
        }
        guard contact || ssao == nil else { throw Problem("Use the SSAO trial for contact shadows.") }
        guard comparison || (strength == nil && split == nil) else {
            throw Problem("Strength and split view require the SUPER v2 trial.")
        }
        guard (0...100).contains(strength ?? 100) else { throw Problem("Use a strength from 0 to 100.") }
        _ = try access(mode, strength, split, ssao, anime, detail, classic)
    }

    func settings() throws -> NativeSettings { try access(nil, nil, nil, nil, nil, nil) }

    // Serialize host edits. DXMT reads one aligned request and owns the report area.
    private func access(_ requested: NativeMode?, _ strength: Int?, _ split: Bool?,
                        _ ssao: Bool?, _ anime: Int?, _ detail: Bool?, _ classic: Bool = false) throws -> NativeSettings {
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
        if created {
            state.mode = defaultMode
            if shadowSelection && local.application != nil { state.inheritComparison(from: local.drive) }
        }
        state.graphics = graphics
        var bytes = [UInt8](repeating: 0, count: size)
        if !created {
            guard pread(fd, &bytes, size, 0) == size else { throw Problem("Cannot read render settings.") }
            let hasClassic = shadowSelection && bytes[2] & 130 == 130
            let flags = comparison ? bytes[2] & (hasClassic ? 0x3f : supportsDetail ? 0xbf : 0xff) : 0
            if comparison && bytes[3] == version && flags <= (graphics ? 11 : contact ? 3 : 1) && bytes[1] <= 100 && bytes[0] <= 2 {
                state.mode = NativeMode.allCases[Int(bytes[0])]
                state.strength = Int(bytes[1])
                state.split = bytes[2] & 1 == 1
                state.anime = Int(flags >> 2)
                state.detail = bytes[2] & 64 != 0
                state.ssao = bytes[2] & 2 == 2
                state.classic = hasClassic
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
            if let ssao, ssao || state.classic == classic {
                state.ssao = ssao
                state.classic = ssao && classic
            }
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
                if state.classic { bytes[2] |= 128 }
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
