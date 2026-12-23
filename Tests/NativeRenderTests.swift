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
        try require(candidate.environment(bay, hud: false, sync: true)["DXMT_IDV_DEPTH"] == nil,
                    "existing native trial has no depth tracing")
        try Data(#"{"environment":{"DXMT_IDV_DEPTH":"v1"},"graphics":{"dxmt":{"dllPath":"lib/dxmt","nativeControl":"v1"}}}"#.utf8)
            .write(to: manifest)
        let trace = try Runtime(runtime.root).environment(bay, hud: false, sync: true)
        try require(trace["DXMT_IDV_DEPTH"] == "v1" && trace["IDV_NATIVE_RENDER"] == nil,
                    "depth candidate still requires a direct client launch")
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
        try reject("v1 strength") { try control.select(.on, strength: 25) }
        try reject("v1 split") { try control.select(.on, split: true) }
        try Data(#"{"graphics":{"dxmt":{"dllPath":"lib/dxmt","nativeControl":"v1","nativeComparison":"v2"}}}"#.utf8)
            .write(to: manifest)
        let modern = try NativeRender(bay, runtime: Runtime(runtime.root))
        try require(modern.comparison, "additive v2 capability")
        let v2 = bay.drive.appendingPathComponent("idv-render-v2.bin")
        try require(try modern.current() == .off, "v2 defaults to OFF")
        let mapped = try FileHandle(forUpdating: v2)
        defer { try? mapped.close() }
        let shared = mmap(nil, 16, PROT_READ, MAP_SHARED, mapped.fileDescriptor, 0)!
        try require(shared != MAP_FAILED, "map extended control")
        defer { munmap(shared, 16) }
        try modern.select(.superMode, strength: 0, split: true)
        try require(shared.load(as: UInt32.self) == 0x02010002, "v2 zero strength")
        try modern.select(nil, strength: 100)
        try require(shared.load(as: UInt32.self) == 0x02016402, "v2 strength preserves split")
        try control.select(.on)
        let reopened = try NativeRender(bay, runtime: Runtime(runtime.root)).settings()
        try require(reopened.mode == .superMode && reopened.split && reopened.strength == 100,
                    "independent of v1 and survives reopen")
        for invalid in [-1, 101] {
            try reject("invalid strength") { try modern.select(.on, strength: invalid) }
        }
        var stamp: [UInt8] {
            withUnsafeBytes(of: UInt32(Date().timeIntervalSince1970)) { Array($0) }
        }
        try mapped.seek(toOffset: 4)
        try mapped.write(contentsOf: Data(stamp + [2, 100, 1, 128, 64, 1, 180, 0]))
        try modern.select(.off)
        try require(try modern.settings().effective.contains("SUPER 100% right · MetalFX spatial 320×180"),
                    "last effective report survives request change")
        try mapped.seek(toOffset: 8)
        try mapped.write(contentsOf: Data([0, 100, 0, 3]))
        try require(try modern.settings().effective.contains("size mismatch"), "surface fallback")
        try mapped.seek(toOffset: 4)
        try mapped.write(contentsOf: Data(repeating: 0, count: 4))
        try require(try modern.settings().effective.contains("Waiting"), "expired report")
        for invalid: [UInt8] in [[3, 100, 1, 2], [2, 101, 0, 2], [2, 100, 2, 2], [2, 100, 1, 3]] {
            try mapped.seek(toOffset: 0)
            try mapped.write(contentsOf: Data(invalid))
            try reject("invalid v2 request") { _ = try modern.settings() }
            try modern.select(.off)
        }
        try require(try modern.current() == .off, "reset malformed v2")
        try require(modern.depthNotice == nil && control.depthNotice == nil, "no trace notice on old trials")
        try Data(#"{"environment":{"DXMT_IDV_DEPTH":"flow"},"graphics":{"dxmt":{"dllPath":"lib/dxmt","nativeControl":"v1","nativeComparison":"v2"}}}"#.utf8)
            .write(to: manifest)
        let diagnostic = try NativeRender(bay, runtime: Runtime(runtime.root))
        try require(diagnostic.depthNotice == "Color only · Depth unverified", "flow describes fallback")
        try MainActor.assumeIsolated { try checkMenu(modern) }
        try reject("no SSAO on flow") { try diagnostic.select(nil, ssao: true) }
        try Data(#"{"environment":{"DXMT_IDV_DEPTH":"flow"},"graphics":{"dxmt":{"dllPath":"lib/dxmt","nativeControl":"v1","nativeComparison":"v2","nativeSSAO":"v1"}}}"#.utf8)
            .write(to: manifest)
        let trial = try NativeRender(bay, runtime: Runtime(runtime.root))
        let v3 = bay.drive.appendingPathComponent("idv-render-v3.bin")
        try require(try !trial.settings().ssao, "contact defaults to off")
        try trial.select(.on, ssao: true)
        try require(try trial.settings().contactReport.contains("Needs SUPER"), "SSAO only with SUPER")
        try trial.select(.superMode, strength: 80, split: true, ssao: true)
        try require(try trial.settings().contactReport.contains("Waiting"), "pending SSAO request")
        try require(try Data(contentsOf: v3).prefix(4) == Data([2, 80, 3, 3]), "v3 request")
        try require(try modern.current() == .off, "v2 is unchanged")
        let report = try FileHandle(forUpdating: v3)
        for (flags, expected) in [(UInt8(3), "SSAO · Active"), (5, "SSAO · No matching depth")] {
            try report.seek(toOffset: 4)
            try report.write(contentsOf: Data(stamp + [2, 80, flags, 128, 64, 1, 180, 0]))
            let state = try trial.settings()
            try require(state.contactReport == expected && state.effective.contains("right"), "contact status")
        }
        try report.seek(toOffset: 0)
        try report.write(contentsOf: Data([2, 80, 4, 3]))
        try report.close()
        try reject("invalid SSAO flags") { _ = try trial.settings() }
        try trial.select(.off)
        try MainActor.assumeIsolated { try checkMenu(trial) }
        try reject("no Anime4K on SSAO") { try trial.select(nil, anime: 1) }
        try Data(#"{"environment":{"DXMT_IDV_DEPTH":"flow"},"graphics":{"dxmt":{"dllPath":"lib/dxmt","nativeControl":"v1","nativeComparison":"v2","nativeSSAO":"v1","nativeGraphics":"v1"}}}"#.utf8)
            .write(to: manifest)
        let graphics = try NativeRender(bay, runtime: Runtime(runtime.root))
        let v4 = bay.drive.appendingPathComponent("idv-render-v4.bin")
        try MainActor.assumeIsolated { try checkMenu(graphics) }
        try graphics.select(.superMode, strength: 80, split: true, ssao: true, anime: 2)
        try require(try Data(contentsOf: v4).prefix(4) == Data([2, 80, 11, 4]), "graphics flags")
        try require(try !trial.settings().ssao, "v3 unaffected")
        try reject("invalid scaler") { try graphics.select(nil, anime: 3) }
        let live = try FileHandle(forUpdating: v4)
        try live.seek(toOffset: 4)
        try live.write(contentsOf: Data(stamp + [2, 80, 19, 128, 64, 1, 180, 0]))
        let active = try graphics.settings()
        try require(active.contactReport == "NNAO · Active" && active.effective.contains("Anime4K 3D AA"), "AA status \(active.contactReport) \(active.effective)")
        try live.seek(toOffset: 10)
        try live.write(contentsOf: Data([37, 0]))
        let bypass = try graphics.settings()
        try require(bypass.contactReport.contains("No matching") && bypass.effective.contains("skipped"), "bypass")
        try live.seek(toOffset: 2)
        try live.write(contentsOf: Data([12]))
        try live.close()
        try reject("invalid graphics flags") { _ = try graphics.settings() }
        try graphics.select(.off)
        try reject("Detail requires runtime support") { try graphics.select(nil, detail: true) }
        try Data(#"{"environment":{"DXMT_IDV_DEPTH":"flow"},"graphics":{"dxmt":{"dllPath":"lib/dxmt","nativeControl":"v1","nativeComparison":"v2","nativeSSAO":"v1","nativeGraphics":"v1","nativeDetail":"v1"}}}"#.utf8)
            .write(to: manifest)
        let detail = try NativeRender(bay, runtime: Runtime(runtime.root))
        try MainActor.assumeIsolated { try checkMenu(detail) }
        try detail.select(.off, strength: 0, split: true, ssao: true, anime: 2)
        try detail.select(nil, detail: true)
        try require(try Data(contentsOf: v4).prefix(4) == Data([2, 100, 75, 4]), "Detail preserves AA and shadows")
        try reject("old graphics cannot interpret new flags") { _ = try graphics.settings() }
        try Data([2, 100, 75, 4] + stamp + [2, 100, 83, 128, 64, 1, 180, 0]).write(to: v4)
        let combined = try detail.settings()
        try require(combined.effective.contains("Anime4K 3D AA 320×180 · Detail") && combined.anime == 2 &&
                    combined.contactReport.contains("Active"), "Detail active with AA and NNAO")
        try detail.select(nil, detail: false)
        try require(try Data(contentsOf: v4).prefix(4) == Data([2, 100, 11, 4]), "return to prior flags")
        try fm.removeItem(at: v4)
        let config = try String(contentsOf: manifest, encoding: .utf8)
            .replacingOccurrences(of: "\"nativeDetail\"", with: "\"shadowSelection\":\"v1\",\"nativeDetail\"")
        try Data(config.utf8).write(to: manifest)
        let full = try NativeRender(bay, runtime: Runtime(runtime.root))
        try modern.select(.on, strength: 46, split: true)
        var migrated = NativeSettings()
        migrated.inheritComparison(from: bay.drive)
        try require(migrated.mode == .on && migrated.strength == 46 && migrated.split, "inherit saved comparison")
        try MainActor.assumeIsolated { try checkMenu(full) }
        try full.select(.superMode, strength: 100, split: false, ssao: true, anime: 2, detail: true, classic: true)
        try require(try Data(contentsOf: v4).prefix(4) == Data([2, 100, 202, 4]), "SSAO alongside Detail and AA")
        try reject("old Detail runtime cannot select classic shadows") { _ = try detail.settings() }
        try full.select(nil, ssao: false)
        try require(try full.settings().classic, "turning off NNAO preserves SSAO")
        try full.select(nil, ssao: false, classic: true)
        try require(try !full.settings().ssao, "turn off SSAO")
        try fm.removeItem(at: v4)
        try fm.removeItem(at: v3)
        try fm.removeItem(at: v2)
        try fm.createSymbolicLink(at: v2, withDestinationURL: sentinel)
        try reject("redirected v2") { try modern.select(.on) }
        try fm.removeItem(at: v2)
        print("Native runtime gating, live mapped modes and file safety passed.")
    }
}
