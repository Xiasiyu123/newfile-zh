import AppKit

/// "Uninstall NewFile…" flow for DMG users. Quitting the app never stops the
/// Finder extension (Finder/pkd owns that process), so dragging the app to
/// the Trash reports "in use". This disables the appex first, then hands the
/// actual deletion to the user — nothing is removed without a drag to Trash.
@MainActor
enum UninstallHelper {
    static func run() {
        let confirm = NSAlert()
        confirm.messageText = "卸载 NewFile？"
        confirm.informativeText = """
            This turns off the Finder extension and reveals NewFile in Finder \
            so you can drag it to the Trash. Nothing is deleted automatically.
            """
        confirm.alertStyle = .warning
        confirm.addButton(withTitle: "继续")
        confirm.addButton(withTitle: "取消")
        let removeSettings = NSButton(
            checkboxWithTitle: "同时删除我保存的文件类型",
            target: nil, action: nil
        )
        removeSettings.state = .off
        confirm.accessoryView = removeSettings
        guard confirm.runModal() == .alertFirstButtonReturn else { return }

        // Stop Finder from loading the appex, then end the running instance.
        // The pkill pattern matches the appex path only, never the host app.
        runTool("/usr/bin/pluginkit",
                ["-e", "ignore", "-i", "dev.newfile.NewFile.NewFileExtension"])
        runTool("/usr/bin/pkill", ["-f", "NewFileExtension.appex"])

        if removeSettings.state == .on {
            let group = FileManager.default
                .homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Group Containers/\(SettingsStore.appGroupID)")
            try? FileManager.default.removeItem(at: group)
        }

        NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])

        let done = NSAlert()
        done.messageText = "访达扩展已停用"
        done.informativeText = "最后把 NewFile 拖到废纸篓即可。NewFile 即将退出。"
        done.addButton(withTitle: "退出 NewFile")
        done.runModal()
        NSApp.terminate(nil)
    }

    private static func runTool(_ path: String, _ args: [String]) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        try? p.run()
        p.waitUntilExit()
    }
}
