import Foundation

extension CoreTests {
    static func checkNative(_ bay: Local, _ runtime: Runtime) throws {
        try reject("nightly lacks control") { _ = try NativeRender(bay, runtime: runtime) }
        let manifest = runtime.root.appendingPathComponent("runtime.json")
        let saved = try Data(contentsOf: manifest)
        defer { try? saved.write(to: manifest) }
        try Data(#"{"graphics":{"dxmt":{"dllPath":"lib/dxmt","nativeControl":"v1"}}}"#.utf8)
            .write(to: manifest)
        let candidate = try Runtime(runtime.root)
        try require(candidate.environment(bay, hud: false, sync: true)["IDV_NATIVE_RENDER"] == nil,
                    "no implicit render control for probes")
        try reject("standalone control") { _ = try NativeRender(Local(root: bay.root), runtime: candidate) }
        let control = try NativeRender(bay, runtime: candidate)
        let file = bay.drive.appendingPathComponent("idv-render-v1.bin")
        try require(try control.current() == .off, "default off")
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        let address = mmap(nil, 1, PROT_READ, MAP_SHARED, handle.fileDescriptor, 0)!
        try require(address != MAP_FAILED, "map control")
        defer { munmap(address, 1) }
        for (level, expected) in zip([NativeMode.on, .superMode, .off], "120".utf8) {
            try control.select(level)
            try require(try control.current() == level, "mode persisted")
            try require(address.load(as: UInt8.self) == expected, "live mapped byte")
        }
        try Data([9]).write(to: file, options: .atomic)
        try reject("malformed mode") { _ = try control.current() }
        try control.select(.off)
        try fm.removeItem(at: file)
        let sentinel = bay.drive.appendingPathComponent("sentinel")
        try Data([77]).write(to: sentinel)
        try fm.createSymbolicLink(at: file, withDestinationURL: sentinel)
        try reject("redirected control") { try control.select(.on) }
        try fm.removeItem(at: file)
        try fm.linkItem(at: sentinel, to: file)
        try reject("hard-linked control") { try control.select(.superMode) }
        try require(try Data(contentsOf: sentinel) == Data([77]), "sentinel intact")
        try fm.removeItem(at: file)
        print("Native runtime gating, live mapped modes and file safety passed.")
    }
}
