import Foundation

// One-time setup for the pinned archive. Reproduce Inno's InstallLocation
// and the product entries from the package's HKCU registry table.
@main
struct Configure {
    static func main() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).resolvingSymlinksInPath()
        let local = Local(root: root, loadingBay: true)
        try local.prepare()
        try local.verifyInstaller()
        let launcher = try local.game()
        let installer = launcher.deletingLastPathComponent()
            .appendingPathComponent("1.5.26.11/LoadingBayInstaller.exe")
        guard try Local.digest(launcher) == "2854c6bc24fbe99223614ba633300d5b3cd1e9a8038ab60e9ec63331bb85412d",
              installer.resolvingSymlinksInPath().path == installer.path,
              try Local.digest(installer) == "f1b0f5c5b40c446550d1cd5ebd1bb293dac643ee695d9d3c00980e8da2e3d232"
        else { throw Problem("Expected the original LoadingBay deployment.") }

        let runtime = try Runtime(local.runtime)
        try runtime.verifySignatures()
        let entries = [
            ("setting", "homeEnum", "2"),
            (#"setting\channel"#, "gameid", "40"),
            (#"setting\channel"#, "channel", "mkt-h55-official"),
            ("upgrade", "launcherVersion", "0.5.0.0"),
            ("upgrade", "installerVersion", "1.5.26.11")
        ]
        let product = #"HKCU\SOFTWARE\LoadingBay\LoadingBayInstaller\"#
        let uninstall = #"HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{E54C5B98-637D-4ADA-AB95-909F72A9D401}_is1"#
        var records = entries.map { (product + $0.0, $0.1, $0.2) }
        records.append((uninstall, "InstallLocation", #"C:\LoadingBay\"#))
        // GetGameInstallPathParam in the installer maps to game 40's InstallPath.
        if CommandLine.arguments.contains("--game-path-only") { records = [] }
        records.append((product + #"game\40"#, "InstallPath", #"C:\Loading Bay Games\Identity V"#))
        for (key, name, value) in records {
            let task = Process()
            task.environment = runtime.environment(local, hud: false, sync: true)
            task.executableURL = runtime.loader
            task.currentDirectoryURL = local.drive
            task.arguments = [#"C:\windows\system32\reg.exe"#, "add",
                              key,
                              "/v", name, "/t", "REG_SZ", "/d", value]
            task.standardInput = FileHandle.nullDevice
            try task.run()
            task.waitUntilExit()
            guard task.terminationStatus == 0 else { throw Problem("Could not create \(name).") }
            print("Registered \(name) = \(value)")
        }
    }
}
