import SwiftUI
import WidgetKit

@main
struct ZoneClockApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                #if os(macOS)
                .frame(minWidth: 420, minHeight: 520)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 460, height: 640)
        #endif
    }
}

/// The app's own list of zones (the widget has its own per-widget list, set from "Edit Widget").
@MainActor
final class ZoneStore: ObservableObject {
    @Published var ids: [String] { didSet { save() } }
    @Published var use24Hour: Bool { didSet { UserDefaults.standard.set(use24Hour, forKey: "use24Hour") } }

    init() {
        ids = UserDefaults.standard.stringArray(forKey: "zones") ?? Array(ZoneInfo.starterIdentifiers.prefix(5))
        use24Hour = UserDefaults.standard.object(forKey: "use24Hour") as? Bool ?? ZoneInfo.localeUses24Hour
    }

    private func save() { UserDefaults.standard.set(ids, forKey: "zones") }

    func add(_ id: String) { if !ids.contains(id) { ids.append(id) } }
}

struct ContentView: View {
    @StateObject private var store = ZoneStore()
    @State private var showingPicker = false

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                List {
                    Section {
                        ForEach(store.ids, id: \.self) { id in
                            ClockRow(id: id, date: context.date, use24Hour: store.use24Hour)
                        }
                        .onDelete { store.ids.remove(atOffsets: $0) }
                        .onMove { store.ids.move(fromOffsets: $0, toOffset: $1) }
                    } header: {
                        Text(ZoneInfo.longDate(context.date, in: .current))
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
                ToolbarItem {
                    Toggle(isOn: $store.use24Hour) { Text("24h") }
                    #if os(macOS)
                        .toggleStyle(.checkbox)
                    #endif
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
