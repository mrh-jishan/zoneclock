import SwiftUI
import WidgetKit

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
                .frame(minWidth: 420, minHeight: 520)
                .background(WindowOpenerCapture())
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 460, height: 640)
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

struct ContentView: View {
    @EnvironmentObject private var store: ZoneStore
    @State private var showingPicker = false

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                List {
                    Section {
                        ForEach(store.ids, id: \.self) { id in
                            ZoneListRow(id: id, date: context.date)
                        }
                        .onDelete { store.ids.remove(atOffsets: $0) }
                        .onMove { store.ids.move(fromOffsets: $0, toOffset: $1) }
                    } header: {
                        Text(ZoneInfo.longDate(context.date, in: .current))
                    }

                    Section("Settings") {
                        Toggle("24-hour clock", isOn: $store.use24Hour).toggleStyle(.switch)
                        #if os(macOS)
                        Toggle("Show in the menu bar", isOn: $store.showMenuBar).toggleStyle(.switch)
                        if store.showMenuBar {
                            MenuBarModeSwitch()
                            Text(store.menuBarIconOnly
                                 ? "A world clock icon sits in the menu bar. Click it to see all your clocks."
                                 : "Click the pin next to a city to show it in the menu bar. Hold ⌘ and drag a city in the menu bar to move it.")
                                .font(.callout).foregroundStyle(.secondary)
                        }
                        #endif
                    }

                    Section("Widget") {
                        Label {
                            Text(widgetHelp)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        } icon: {
                            Image(systemName: "square.grid.2x2")
                        }
                        Button("Refresh Widgets") { WidgetCenter.shared.reloadAllTimelines() }
                    }
                }
                #if os(macOS)
                .listStyle(.inset(alternatesRowBackgrounds: false))
                #endif
            }
            .navigationTitle("ZoneClock")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingPicker = true } label: { Label("Add Time Zone", systemImage: "plus") }
                }
                #if os(iOS)
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                #endif
            }
            .sheet(isPresented: $showingPicker) {
                ZonePicker(existing: Set(store.ids)) { store.add($0) }
            }
        }
    }

    private var widgetHelp: String {
        #if os(iOS)
        "Long-press your Home Screen or Lock Screen, tap Edit > Add Widget, and pick ZoneClock. Then long-press the widget > Edit Widget to choose its time zones."
        #else
        "Right-click the desktop > Edit Widgets, search for ZoneClock and drag it out. Then right-click the widget > Edit \"World Clock\" to choose its time zones."
        #endif
    }
}

/// A city in the main list: pin + clock, with a hover remove button and a right-click menu.
private struct ZoneListRow: View {
    @EnvironmentObject private var store: ZoneStore
    let id: String
    let date: Date
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 8) {
            #if os(macOS)
            PinButton(id: id)
            #endif
            ClockRow(id: id, date: date, use24Hour: store.use24Hour)
            #if os(macOS)
            Button {
                withAnimation { store.remove(id) }
            } label: {
                Image(systemName: "minus.circle.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(.white, .red)
            }
            .buttonStyle(.plain)
            .help("Remove \(ZoneInfo.city(id))")
            .opacity(hovering ? 1 : 0)
            .allowsHitTesting(hovering)
            #endif
        }
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .contextMenu {
            #if os(macOS)
            Button(store.isPinned(id) ? "Remove from Menu Bar" : "Show in Menu Bar") { store.togglePin(id) }
            Divider()
            #endif
            Button("Remove \(ZoneInfo.city(id))", role: .destructive) {
                withAnimation { store.remove(id) }
            }
        }
    }
}

#if os(macOS)
private struct PinButton: View {
    @EnvironmentObject private var store: ZoneStore
    let id: String
    var body: some View {
        let pinned = store.isPinned(id)
        Button { store.togglePin(id) } label: {
            Image(systemName: pinned ? "pin.fill" : "pin")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(pinned ? Color.accentColor : Color.secondary.opacity(0.6))
                .rotationEffect(.degrees(45))
                .frame(width: 16, height: 16)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(pinned ? "Remove from menu bar" : "Show in menu bar")
    }
}

/// The panel that drops down from the menu bar clock.
/// Off: one clock per pinned city in the menu bar. On: a single globe icon.
struct MenuBarModeSwitch: View {
    @EnvironmentObject private var store: ZoneStore
    var compact = false
    var body: some View {
        if compact {
            HStack {
                Text("Menu bar icon only")
                Spacer()
                Toggle("Menu bar icon only", isOn: $store.menuBarIconOnly)
                    .toggleStyle(.switch).labelsHidden().controlSize(.mini)
            }
        } else {
            Toggle("Show icon only", isOn: $store.menuBarIconOnly).toggleStyle(.switch)
        }
    }
}

/// Remembers SwiftUI's openWindow action so AppKit code can reopen the main window.
private struct WindowOpenerCapture: View {
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Color.clear.onAppear { MainWindow.openAction = openWindow }
    }
}

struct MenuBarPanel: View {
    @EnvironmentObject private var store: ZoneStore
    var close: () -> Void = {}
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                VStack(alignment: .leading, spacing: 0) {
                    Text(ZoneInfo.longDate(context.date, in: .current))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 6)
                    ForEach(store.ids, id: \.self) { id in
                        MenuClockRow(id: id, date: context.date)
                    }
                }
            }
            .padding(12)

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                MenuBarModeSwitch(compact: true)
                HStack {
                    Text("24-hour clock")
                    Spacer()
                    Toggle("24-hour clock", isOn: $store.use24Hour).toggleStyle(.switch).labelsHidden().controlSize(.mini)
                }
                HStack {
                    Text("Show in Dock")
                    Spacer()
                    Toggle("Show in Dock", isOn: $store.showInDock).toggleStyle(.switch).labelsHidden().controlSize(.mini)
                }
                HStack {
                    Text("Open at login")
                    Spacer()
                    Toggle("Open at login", isOn: $launchAtLogin).toggleStyle(.switch).labelsHidden().controlSize(.mini)
                        .onChange(of: launchAtLogin) { _, on in
                            do {
                                if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                            } catch {
                                launchAtLogin = SMAppService.mainApp.status == .enabled
                            }
                        }
                }
            }
            .font(.callout)
            .padding(12)

            Divider()

            HStack {
                Button("Edit Time Zones...") {
                    close()
                    MainWindow.show()
                }
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
            .buttonStyle(.borderless)
            .padding(12)
        }
        .frame(width: 300)
    }
}

private struct MenuClockRow: View {
    @EnvironmentObject private var store: ZoneStore
    let id: String
    let date: Date

    var body: some View {
        let tz = TimeZone(identifier: id) ?? .current
        let day = ZoneInfo.isDaytime(date, in: tz)
        HStack(spacing: 8) {
            Button { store.togglePin(id) } label: {
                Image(systemName: store.isPinned(id) ? "pin.fill" : "pin")
                    .rotationEffect(.degrees(45))
                    .foregroundStyle(store.isPinned(id) ? Color.accentColor : Color.secondary.opacity(0.5))
                    .frame(width: 14)
            }
            .buttonStyle(.plain)
            .help(store.isPinned(id) ? "Remove from menu bar" : "Show in menu bar")
            Image(systemName: day ? "sun.max.fill" : "moon.fill")
                .font(.caption)
                .foregroundStyle(day ? .orange : .indigo)
                .frame(width: 14)
            VStack(alignment: .leading, spacing: 0) {
                Text(ZoneInfo.city(id)).font(.callout.weight(.semibold))
                Text("\(ZoneInfo.shortDate(date, in: tz)) · \(ZoneInfo.relativeOffset(tz, at: date))")
                    .font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(ZoneInfo.time(date, in: tz, use24Hour: store.use24Hour))
                    .font(.system(size: 18, weight: .medium, design: .rounded))
                    .monospacedDigit()
                Text(ZoneInfo.amPM(date, in: tz, use24Hour: store.use24Hour))
                    .font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
#endif

private struct ClockRow: View {
    let id: String
    let date: Date
    let use24Hour: Bool

    var body: some View {
        let tz = TimeZone(identifier: id) ?? .current
        let day = ZoneInfo.isDaytime(date, in: tz)
        HStack(spacing: 12) {
            Image(systemName: day ? "sun.max.fill" : "moon.fill")
                .foregroundStyle(day ? .orange : .indigo)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(ZoneInfo.city(id)).font(.headline)
                Text("\(ZoneInfo.shortDate(date, in: tz)) · \(ZoneInfo.relativeOffset(tz, at: date)) · \(ZoneInfo.gmtOffset(tz, at: date))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(ZoneInfo.time(date, in: tz, use24Hour: use24Hour))
                    .font(.system(size: 30, weight: .medium, design: .rounded))
                    .monospacedDigit()
                Text(ZoneInfo.amPM(date, in: tz, use24Hour: use24Hour))
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct ZonePicker: View {
    let existing: Set<String>
    let onPick: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var results: [String] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return ZoneInfo.allIdentifiers }
        let abbrev = TimeZone(abbreviation: q.uppercased())?.identifier
        return ZoneInfo.allIdentifiers.filter {
            $0 == abbrev
                || $0.lowercased().replacingOccurrences(of: "_", with: " ").contains(q)
                || ZoneInfo.zoneName($0).lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List(results, id: \.self) { id in
                Button {
                    onPick(id)
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(ZoneInfo.city(id)).foregroundStyle(.primary)
                            Text("\(ZoneInfo.region(id)) · \(ZoneInfo.zoneName(id))")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if existing.contains(id) {
                            Image(systemName: "checkmark").foregroundStyle(.tint)
                        } else if let tz = TimeZone(identifier: id) {
                            Text(ZoneInfo.gmtOffset(tz)).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(existing.contains(id))
            }
            .searchable(text: $query, prompt: "City, region or abbreviation")
            .navigationTitle("Add Time Zone")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
        #if os(macOS)
        .frame(width: 420, height: 520)
        #endif
    }
}
