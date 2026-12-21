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

struct NativeRender {
    let local: Local

    init(_ local: Local, runtime: Runtime) throws {
        guard local.loadingBay, runtime.nativeControl else {
            throw Problem("Native controls require the experimental Loading Bay runtime.")
        }
        self.local = local
    }

    func current() throws -> NativeMode {
        try access(nil)
    }

    func select(_ mode: NativeMode) throws {
        _ = try access(mode)
    }

    // Never replace or truncate a mapped file. DXMT sees the byte on its next present.
    private func access(_ requested: NativeMode?) throws -> NativeMode {
        let mapping = local.prefix.appendingPathComponent("dosdevices/c:")
        guard local.drive.resolvingSymlinksInPath().path == local.drive.path,
              mapping.resolvingSymlinksInPath().path == local.drive.path else {
            throw Problem("Run checks to prepare the private C: drive first.")
        }
        let file = local.drive.appendingPathComponent("idv-render-v1.bin")
        let flags = O_RDWR | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK
        var fd = open(file.path, flags | O_CREAT | O_EXCL, 0o600)
        let created = fd >= 0
        if !created && errno == EEXIST { fd = open(file.path, flags) }
        guard fd >= 0 else { throw Problem("Cannot open the render control.") }
        defer { close(fd) }
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG,
              info.st_nlink == 1, info.st_uid == geteuid(),
              created || info.st_size == 1 else {
            throw Problem("Unexpected render control file.")
        }
        if created || requested != nil {
            var value = (requested ?? .off).byte
            guard pwrite(fd, &value, 1, 0) == 1 else {
                throw Problem("Could not update the native render mode.")
            }
        }
        var value: UInt8 = 0
        guard pread(fd, &value, 1, 0) == 1,
              let mode = NativeMode.allCases.first(where: { $0.byte == value }) else {
            throw Problem("Invalid render mode. Select OFF to reset it.")
        }
        return mode
    }
}
