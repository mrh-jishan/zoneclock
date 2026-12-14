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

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        if UserDefaults.standard.object(forKey: "showInDock") as? Bool == false {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        StatusBarController.shared.start()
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
