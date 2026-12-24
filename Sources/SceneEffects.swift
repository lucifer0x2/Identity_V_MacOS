import Foundation

// The effects that the renderer adds to the scene. It reads this small text file once a second: "name = on" or "name = 70".
struct SceneEffects: Equatable {
    struct Effect {
        let key, title, help: String
        var amount: String?
        var standard = 50
    }
    // Names and order of the game's menu View > Picture Effects.
    static let all = [
        Effect(key: "shadows", title: "Character shadows", help: "Sharp shadows of characters, traced on the GPU.",
               amount: "shadow", standard: 70),
        Effect(key: "reflections", title: "Reflections", help: "Wet ground that mirrors the scene.", amount: "wet"),
        Effect(key: "lamps", title: "Lamp light", help: "Lamps light what is around them.", amount: "glow"),
        Effect(key: "shafts", title: "Light shafts", help: "Haze that shows the light and what blocks it.", amount: "haze"),
        Effect(key: "late", title: "Late camera",
               help: "Fills the 120 Hz display between two frames of the game while the camera turns."),
        Effect(key: "late_mouse", title: "Follow the mouse", help: "Late camera also turns to where the mouse is now.")
    ]
    static let limit = 4096 // The renderer reads no longer file.

    var on: Set<String> = []
    var amounts = Dictionary(uniqueKeysWithValues: all.compactMap { effect in effect.amount.map { ($0, effect.standard) } })

    // Name and value as the renderer reads them: everything after # is a comment.
    private static func entry(_ line: Substring) -> (String, String)? {
        let bare = line.prefix { $0 != "#" }
        guard let equals = bare.firstIndex(of: "=") else { return nil }
        func trim(_ part: Substring) -> String { part.trimmingCharacters(in: .whitespaces) }
        return (trim(bare[..<equals]), trim(bare[bare.index(after: equals)...]))
    }

    init(_ text: String = "") {
        for line in text.split(whereSeparator: \.isNewline) {
            guard let (key, value) = Self.entry(line) else { continue }
            if Self.all.contains(where: { $0.key == key }) {
                if value == "on" { on.insert(key) } else if value == "off" { on.remove(key) }
            } else if amounts[key] != nil, value.count <= 3, value.utf8.allSatisfy({ (48...57).contains($0) }),
                      let percent = Int(value), percent <= 100 {
                amounts[key] = percent
            }
        }
    }

    // Lines that this launcher does not know stay as they are.
    func text(replacing old: String) -> String {
        var lines = old.split(whereSeparator: \.isNewline).filter { line in
            guard let key = Self.entry(line)?.0 else { return true }
            return amounts[key] == nil && !Self.all.contains { $0.key == key }
        }.map(String.init)
        for effect in Self.all {
            lines.append("\(effect.key) = \(on.contains(effect.key) ? "on" : "off")")
            if let amount = effect.amount { lines.append("\(amount) = \(amounts[amount] ?? effect.standard)") }
        }
        return lines.joined(separator: "\n") + "\n"
    }
}

struct SceneControl {
    let file: URL

    // Only a runtime that says so has these effects. FineWine keeps them locked, because they have frozen a Mac.
    init?(_ local: Local, runtime: Runtime) {
        guard local.test != nil, runtime.sceneEffects, let path = runtime.environment(local, hud: false, sync: true)["DXMT_IDV_CONTROL"],
              path.hasPrefix(local.drive.path + "/"), !path.contains("/../") else { return nil }
        file = URL(fileURLWithPath: path)
    }

    private func read() throws -> String {
        let folder = file.deletingLastPathComponent()
        guard folder.resolvingSymlinksInPath().path == folder.path else { throw Problem("Unexpected scene effects folder.") }
        let fd = open(file.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard fd >= 0 else {
            if errno == ENOENT { return "" }
            throw Problem("Cannot read the scene effects.")
        }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG, info.st_nlink == 1, info.st_uid == geteuid(),
              case let data = try handle.read(upToCount: SceneEffects.limit + 1) ?? Data(), data.count <= SceneEffects.limit,
              let text = String(data: data, encoding: .utf8) else { throw Problem("Unexpected scene effects file.") }
        return text
    }

    func load() throws -> SceneEffects { SceneEffects(try read()) }

    // Changes only what `edit` touches, whatever another tool has written since the last look. The renderer never sees half a file.
    @discardableResult
    func change(_ edit: (inout SceneEffects) -> Void) throws -> SceneEffects {
        let old = try read()
        var effects = SceneEffects(old)
        edit(&effects)
        let data = Data(effects.text(replacing: old).utf8)
        guard data.count <= SceneEffects.limit else { throw Problem("The scene effects file is too long.") }
        let draft = file.deletingLastPathComponent().appendingPathComponent(".idv-effects." + UUID().uuidString)
        let fd = open(draft.path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard fd >= 0 else { throw Problem("Cannot write the scene effects.") }
        do {
            let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
            try handle.write(contentsOf: data)
            try handle.close()
            guard rename(draft.path, file.path) == 0 else { throw Problem("Cannot write the scene effects.") }
        } catch {
            unlink(draft.path)
            throw error
        }
        return effects
    }
}
