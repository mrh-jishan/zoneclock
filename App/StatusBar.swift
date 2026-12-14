#if os(macOS)
import AppKit
import Combine
import SwiftUI

/// Puts each pinned city in the menu bar as its own native status item, so it uses the
/// system menu bar font (same as the clock, battery and Wi-Fi) and can be Cmd-dragged
/// to a new spot. macOS remembers each item's position through its autosave name.
@MainActor
final class StatusBarController: NSObject {
    static let shared = StatusBarController()

    private var items: [String: NSStatusItem] = [:]
    private var cancellable: AnyCancellable?
    private let popover = NSPopover()
    private let globeKey = "__globe"
    private let groupKey = "__group"
    private var store: ZoneStore { ZoneStore.shared }

    func start() {
        popover.behavior = .transient
        popover.animates = true
        let host = NSHostingController(
            rootView: MenuBarPanel(close: { [weak self] in self?.popover.performClose(nil) })
                .environmentObject(ZoneStore.shared)
        )
        host.sizingOptions = .preferredContentSize   // grow/shrink with the panel (e.g. Settings)
        popover.contentViewController = host
        // Re-sync after every store change (pins, 24h, the minute tick).
        cancellable = store.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.sync() }
        sync()
        // Launch with --show-panel to open the panel right away (handy for screenshots/testing).
        if ProcessInfo.processInfo.arguments.contains("--show-panel") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                if let button = self?.items.values.first?.button { self?.toggle(button) }
            }
        }
    }

    private func sync() {
        var wanted: [String] = []
        if store.showMenuBar {
            let pinned = store.menuBarIconOnly ? [] : store.ids.filter(store.menuBarIds.contains)
            if pinned.isEmpty { wanted = [globeKey] }
            else if store.menuBarGrouped { wanted = [groupKey] }
            else { wanted = pinned }
        }

        // If the item the panel hangs from is about to go away, reopen it on the new one.
        var reopen = false
        if popover.isShown, items.keys.contains(where: { !wanted.contains($0) }) {
            popover.close()
            reopen = true
        }
        for (key, item) in items where !wanted.contains(key) {
            NSStatusBar.system.removeStatusItem(item)
            items[key] = nil
        }

        // Add right-to-left so a fresh set of items appears in list order.
        for key in wanted.reversed() where items[key] == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            item.autosaveName = "ZoneClock.\(key)"
            item.button?.target = self
            item.button?.action = #selector(toggle(_:))
            items[key] = item
        }

        for (key, item) in items {
            guard let button = item.button else { continue }
            if key == globeKey {
                button.title = ""
                // A globe with a clock badge reads as "world clock" at menu bar size.
                let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
                let image = (NSImage(systemSymbolName: "globe.badge.clock", accessibilityDescription: "ZoneClock")
                    ?? NSImage(systemSymbolName: "clock", accessibilityDescription: "ZoneClock"))?
                    .withSymbolConfiguration(config)
                image?.isTemplate = true
                button.image = image
                button.toolTip = "ZoneClock"
            } else if key == groupKey {
                // All pinned cities in one item, in the app's list order.
                let pinned = store.ids.filter(store.menuBarIds.contains)
                button.image = nil
                button.title = pinned.map(store.menuBarText(for:)).joined(separator: "   ")
                button.toolTip = pinned.map(ZoneInfo.city).joined(separator: ", ")
            } else {
                button.image = nil
                button.title = store.menuBarText(for: key)
                button.toolTip = ZoneInfo.city(key)
            }
        }

        if reopen, let first = wanted.first, let button = items[first]?.button {
            DispatchQueue.main.async { [weak self] in
                self?.popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            }
        }
    }

    @objc private func toggle(_ sender: NSStatusBarButton) {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}

/// Opens (or brings back) the main window from AppKit code.
@MainActor
enum MainWindow {
    static var openAction: OpenWindowAction?

    static func show() {
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix("main") == true && $0.canBecomeMain }) {
            window.makeKeyAndOrderFront(nil)
        } else {
            openAction?(id: "main")
        }
        NSApp.activate(ignoringOtherApps: true)
    }
}
#endif
