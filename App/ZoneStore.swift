import SwiftUI
#if os(macOS)
import AppKit
#endif

/// The app's own list of zones (the widget has its own per-widget list, set from "Edit Widget").
@MainActor
final class ZoneStore: ObservableObject {
    static let shared = ZoneStore()
    private let defaults = UserDefaults.standard

    @Published var ids: [String] { didSet { defaults.set(ids, forKey: "zones"); menuBarIds.removeAll { !ids.contains($0) } } }
    @Published var use24Hour: Bool { didSet { defaults.set(use24Hour, forKey: "use24Hour") } }
    /// Zones pinned to the macOS menu bar, kept in the same order as `ids`.
    @Published var menuBarIds: [String] { didSet { defaults.set(menuBarIds, forKey: "menuBarZones") } }
    @Published var showMenuBar: Bool { didSet { defaults.set(showMenuBar, forKey: "showMenuBar") } }
    /// true: a single globe icon in the menu bar; false: one clock per pinned city.
    @Published var menuBarIconOnly: Bool { didSet { defaults.set(menuBarIconOnly, forKey: "menuBarIconOnly") } }
    /// true: all pinned clocks share one menu bar item (one click target); false: one item per city.
    @Published var menuBarGrouped: Bool { didSet { defaults.set(menuBarGrouped, forKey: "menuBarGrouped") } }
    @Published var showInDock: Bool {
        didSet {
            defaults.set(showInDock, forKey: "showInDock")
            #if os(macOS)
            NSApp.setActivationPolicy(showInDock ? .regular : .accessory)
            if showInDock { NSApp.activate(ignoringOtherApps: true) }
            #endif
        }
    }
    /// Ticks on every minute boundary so the menu bar text stays current.
    @Published private(set) var now = Date.now
    private var timer: Timer?

    init() {
        let ids = defaults.stringArray(forKey: "zones") ?? Array(ZoneInfo.starterIdentifiers.prefix(5))
        self.ids = ids
        use24Hour = defaults.object(forKey: "use24Hour") as? Bool ?? ZoneInfo.localeUses24Hour
        // Default: the first two zones that aren't local time (the system clock already shows that).
        menuBarIds = defaults.stringArray(forKey: "menuBarZones")
            ?? Array(ids.filter { $0 != TimeZone.current.identifier }.prefix(2))
        showMenuBar = defaults.object(forKey: "showMenuBar") as? Bool ?? true
        menuBarIconOnly = defaults.bool(forKey: "menuBarIconOnly")
        menuBarGrouped = defaults.object(forKey: "menuBarGrouped") as? Bool ?? true
        showInDock = defaults.object(forKey: "showInDock") as? Bool ?? true
        scheduleTick()
    }

    private func scheduleTick() {
        let next = (Calendar.current.dateInterval(of: .minute, for: .now)?.end ?? .now.addingTimeInterval(60))
        let t = Timer(fire: next.addingTimeInterval(0.05), interval: 0, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.now = .now
                self?.scheduleTick()
            }
        }
        t.tolerance = 0.5   // let macOS batch this wake-up with other timers (saves energy)
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func add(_ id: String) { if !ids.contains(id) { ids.append(id) } }

    func remove(_ id: String) { ids.removeAll { $0 == id } }

    func isPinned(_ id: String) -> Bool { menuBarIds.contains(id) }

    func togglePin(_ id: String) {
        if isPinned(id) { menuBarIds.removeAll { $0 == id } }
        else { menuBarIds = ids.filter { $0 == id || menuBarIds.contains($0) } }
    }

    /// e.g. "NY 7:18 AM", same style as the system clock.
    func menuBarText(for id: String) -> String {
        let tz = TimeZone(identifier: id) ?? .current
        let ampm = ZoneInfo.amPM(now, in: tz, use24Hour: use24Hour)
        return "\(ZoneInfo.shortCode(id)) \(ZoneInfo.time(now, in: tz, use24Hour: use24Hour))\(ampm.isEmpty ? "" : " " + ampm)"
    }
}
