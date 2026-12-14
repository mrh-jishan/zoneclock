import SwiftUI

@main
struct ZoneClockApp: App {
    @StateObject private var store = ZoneStore.shared
    #if os(macOS)
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    #endif

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView()
                .environmentObject(store)
                #if os(macOS)
                .frame(minWidth: 440, minHeight: 560)
                .background(WindowOpenerCapture())
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 480, height: 720)
        .windowToolbarStyle(.unifiedCompact)
        #endif
    }
}

#if os(macOS)
import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        if UserDefaults.standard.object(forKey: "showInDock") as? Bool == false {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    /// Set by the panel's Quit button: the only in-app way to fully quit while the menu bar clock is on.
    static var allowQuit = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        StatusBarController.shared.start()
        enableOpenAtLoginOnce()
    }

    /// ⌘Q, the app menu's Quit and the Dock's Quit just close windows while the menu bar
    /// clock is on, so it stays in the menu bar until you turn it off. Logging out,
    /// restarting and shutting down still quit normally.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if Self.allowQuit || !ZoneStore.shared.showMenuBar || isSystemQuit() { return .terminateNow }
        for window in NSApp.windows where window.isVisible && window.canBecomeMain { window.close() }
        return .terminateCancel
    }

    /// Logout / restart / shutdown send a quit event carrying a "reason".
    private func isSystemQuit() -> Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent else { return false }
        return event.attributeDescriptor(forKeyword: AEKeyword(kAEQuitReason)) != nil
    }

    /// Turn on Open at login the first time the app runs, so the menu bar clock comes back after a restart.
    private func enableOpenAtLoginOnce() {
        let key = "didEnableOpenAtLogin"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        try? SMAppService.mainApp.register()
    }

    /// Clicking the Dock icon with no window open brings the window back.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { MainWindow.show() }
        return true
    }

    /// Keep running in the menu bar when the last window closes.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

/// Remembers SwiftUI's openWindow action so AppKit code can reopen the main window.
struct WindowOpenerCapture: View {
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Color.clear.onAppear { MainWindow.openAction = openWindow }
    }
}
#endif
