import AppKit
import Sparkle
import SwiftUI

@main
struct NewFileApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    private static let sponsorsURL = URL(string: "https://github.com/sponsors/mariusgm")!

    private let updaterController = SPUStandardUpdaterController(
        startingUpdater: true,
        updaterDelegate: nil,
        userDriverDelegate: nil
    )

    var body: some Scene {
        WindowGroup("NewFile") {
            ContentView()
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        // 右键「解除拦截」用 URL 唤起主程序时不要新建主窗口，
        // 只弹解除结果的小弹窗（见 AppDelegate.unblock）。
        .handlesExternalEvents(matching: [])
        .commands {
            // No File → New NewFile Window: it opened a second setup window and
            // read like "create a new file". The Dock icon reopens the window.
            CommandGroup(replacing: .newItem) {}
            CommandGroup(after: .appInfo) {
                Button("检查更新…") {
                    updaterController.checkForUpdates(nil)
                }
                Divider()
                // Tip link only: opens the GitHub Sponsors page in the browser.
                // Leave it out of any Mac App Store build (App Review 3.1.1).
                Button("支持 NewFile…" ) {
                    NSWorkspace.shared.open(Self.sponsorsURL)
                }
                Button("卸载 NewFile…" ) {
                    UninstallHelper.run()
                }
            }
            // One Settings window for every entry point (see
            // PreferencesWindowController); no SwiftUI Settings scene.
            CommandGroup(replacing: .appSettings) {
                Button("设置…" ) {
                    PreferencesWindowController.shared.show()
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        // Removes Show Tab Bar / Show All Tabs from the View menu: the setup
        // and Settings windows have nothing to tab.
        NSWindow.allowsAutomaticWindowTabbing = false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        DistributedNotificationCenter.default().addObserver(
            forName: NewFileNotification.openPreferences,
            object: nil,
            queue: .main
        ) { _ in
            // Clear the latch so a later cold launch doesn't replay this.
            SettingsStore.appGroupStore()?.pendingOpenPreferences = false
            Task { @MainActor in
                PreferencesWindowController.shared.show()
            }
        }

        // Consume the launch latch set by the extension. The distributed
        // notification posted right before NSWorkspace.shared.open lands
        // before this observer registers, so when the app is launched cold
        // the notification is missed — the latch is the durable handoff.
        if let store = SettingsStore.appGroupStore(), store.pendingOpenPreferences {
            store.pendingOpenPreferences = false
            Task { @MainActor in
                PreferencesWindowController.shared.show()
            }
        }

        verifyAppGroup()
    }

    // 右键「解除拦截」由访达扩展通过 newfile-zh://unblock 交给主程序执行：
    // 扩展是沙盒进程，直接改其他软件的 quarantine 标记会被拦。
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme == "newfile-zh" && url.host == "unblock" {
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            // 不限类型：.app、.command、脚本、文件夹都解除（文件夹递归）。
            // 只挡系统目录，防止误选后递归改系统文件标记。
            let blockedPrefixes = ["/System", "/Library", "/usr", "/bin", "/sbin", "/private"]
            var paths = items.filter { $0.name == "path" }.compactMap { $0.value }
                .filter { path in
                    path != "/" && FileManager.default.fileExists(atPath: path)
                        && !blockedPrefixes.contains { path == $0 || path.hasPrefix($0 + "/") }
                }
            if items.contains(where: { $0.name == "all" && $0.value == "1" }) {
                let apps = (try? FileManager.default.contentsOfDirectory(atPath: "/Applications")) ?? []
                paths = apps.filter { $0.hasSuffix(".app") }.map { "/Applications/" + $0 }
            }
            unblock(paths)
        }
    }

    private func unblock(_ paths: [String]) {
        var ok = 0
        var failed: [String] = []
        for path in paths {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
            // 只删 quarantine 拦截标记，不清其他扩展属性。
            p.arguments = ["-dr", "com.apple.quarantine", path]
            p.standardOutput = Pipe()
            p.standardError = Pipe()
            do {
                try p.run()
                p.waitUntilExit()
                // 没有 quarantine 标记时 xattr 也报错，那种情况算已解除。
                if p.terminationStatus == 0 || !hasQuarantine(path) {
                    ok += 1
                } else {
                    failed.append((path as NSString).lastPathComponent)
                }
            } catch {
                failed.append((path as NSString).lastPathComponent)
            }
        }
        let alert = NSAlert()
        if failed.isEmpty {
            alert.messageText = "解除拦截完成"
            let names = paths.prefix(3).map { ($0 as NSString).lastPathComponent }
            alert.informativeText = "已解除 \(ok) 项拦截（\(names.joined(separator: "、"))\(paths.count > 3 ? " 等" : "")），现在可以直接打开。"
        } else {
            alert.messageText = "部分软件没解除成功"
            alert.informativeText = "成功 \(ok) 个，失败：\(failed.joined(separator: "、"))。\n失败的多半是系统软件或需要管理员权限，不用管它。"
            alert.alertStyle = .warning
        }
        alert.addButton(withTitle: "好")
        // 只保留这个小弹窗：主程序是被右键「解除拦截」唤起的，
        // 后面的主窗口不要露出来，点「好」后直接退出。
        for window in NSApp.windows {
            window.orderOut(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
        NSApp.terminate(nil)
    }

    private func hasQuarantine(_ path: String) -> Bool {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
        p.arguments = ["-p", "com.apple.quarantine", path]
        p.standardOutput = Pipe()
        p.standardError = Pipe()
        guard (try? p.run()) != nil else { return true }
        p.waitUntilExit()
        return p.terminationStatus == 0
    }

    private func verifyAppGroup() {
        if SettingsStore.appGroupStore() == nil {
            let alert = NSAlert()
            alert.messageText = "NewFile 配置有误"
            alert.informativeText = """
                NewFile 无法访问共享设置存储。\
                通常需要重新安装 App。\
                修复前，设置无法在 App 与访达扩展之间同步。
                """
            alert.alertStyle = .warning
            alert.addButton(withTitle: "好")
            alert.runModal()
        }
    }
}
