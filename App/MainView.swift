import SwiftUI
import WidgetKit

struct ContentView: View {
    @EnvironmentObject private var store: ZoneStore
    @State private var showingPicker = false
    @State private var travelMinutes: Double = 0

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { context in
                let date = context.date.addingTimeInterval(travelMinutes * 60)
                List {
                    HeroClock(date: date, use24Hour: store.use24Hour, traveling: travelMinutes != 0)
                        .padding(.vertical, 6)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)

                    Section {
                        if store.ids.isEmpty {
                            emptyState
                        }
                        ForEach(store.ids, id: \.self) { id in
                            ZoneListRow(id: id, date: date, traveling: travelMinutes != 0)
                        }
                        .onDelete { store.ids.remove(atOffsets: $0) }
                        .onMove { store.ids.move(fromOffsets: $0, toOffset: $1) }
                    } header: {
                        SectionTitle("World Clocks", trailing: store.ids.count > 1 ? hint : nil)
                    }

                    Section {
                        Toggle("24-hour clock", isOn: $store.use24Hour).toggleStyle(.switch)
                        #if os(macOS)
                        Toggle("Show in the menu bar", isOn: $store.showMenuBar).toggleStyle(.switch)
                        if store.showMenuBar {
                            Toggle("Show icon only", isOn: $store.menuBarIconOnly).toggleStyle(.switch)
                            if !store.menuBarIconOnly {
                                Toggle("Group clocks into one item", isOn: $store.menuBarGrouped).toggleStyle(.switch)
                            }
                        }
                        Toggle("Show in Dock", isOn: $store.showInDock).toggleStyle(.switch)
                        #endif
                    } header: {
                        SectionTitle("Settings")
                    } footer: {
                        #if os(macOS)
                        if store.showMenuBar {
                            Text(store.menuBarIconOnly
                                 ? "A world clock icon sits in the menu bar. Click it to see all your clocks."
                                 : store.menuBarGrouped
                                    ? "Pinned cities share one menu bar item; click it to see all clocks. Reorder them by dragging cities above. Hold ⌘ and drag the item to move it."
                                    : "Each pinned city is its own menu bar item. Hold ⌘ and drag one to move it.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        #endif
                    }

                    Section {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "square.grid.2x2.fill")
                                .font(.title3)
                                .foregroundStyle(.tint)
                            Text(widgetHelp)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, 2)
                    } header: {
                        SectionTitle("Widget")
                    }
                }
                #if os(macOS)
                .listStyle(.inset(alternatesRowBackgrounds: false))
                #else
                .listStyle(.insetGrouped)
                #endif
                .animation(.snappy, value: store.ids)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    TimeTravelControl(minutes: $travelMinutes)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.bar)
                        .overlay(alignment: .top) { Divider() }
                }
            }
            .navigationTitle("ZoneClock")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingPicker = true } label: { Label("Add Time Zone", systemImage: "plus") }
                        .keyboardShortcut("n", modifiers: .command)
                        .help("Add a time zone (⌘N)")
                }
                #if os(iOS)
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                #endif
            }
            .sheet(isPresented: $showingPicker) {
                ZonePicker(existing: Set(store.ids)) { store.add($0) }
            }
            .onChange(of: store.ids) { _, _ in WidgetCenter.shared.reloadAllTimelines() }
        }
    }

    private var hint: String {
        #if os(macOS)
        "Drag to reorder · hover for actions"
        #else
        "Swipe to remove"
        #endif
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "globe.badge.clock")
                .font(.system(size: 34))
                .foregroundStyle(.tint)
            Text("No time zones yet").font(.headline)
            Button("Add Time Zone") { showingPicker = true }
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private var widgetHelp: String {
        #if os(iOS)
        "Long-press your Home Screen or Lock Screen, tap Edit › Add Widget and pick ZoneClock. Long-press the widget › Edit Widget to choose its time zones."
        #else
        "Right-click the desktop › Edit Widgets, search for ZoneClock and drag it out. Right-click the widget › Edit \"World Clock\" to choose its time zones."
        #endif
    }
}

private struct SectionTitle: View {
    let title: String
    var trailing: String?
    init(_ title: String, trailing: String? = nil) { self.title = title; self.trailing = trailing }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
            Spacer()
            if let trailing {
                Text(trailing).font(.system(size: 11)).foregroundStyle(.tertiary)
            }
        }
        .textCase(nil)
    }
}

/// A city in the main list, with pin and remove actions on hover and in the right-click menu.
private struct ZoneListRow: View {
    @EnvironmentObject private var store: ZoneStore
    let id: String
    let date: Date
    let traveling: Bool
    @State private var hovering = false

    var body: some View {
        ZoneClockRow(id: id, date: date, use24Hour: store.use24Hour,
                     pinned: store.isPinned(id) && store.showMenuBar, traveling: traveling) {
            #if os(macOS)
            HStack(spacing: 4) {
                IconButton(systemImage: store.isPinned(id) ? "pin.slash" : "pin",
                           help: store.isPinned(id) ? "Remove from menu bar" : "Show in menu bar",
                           tint: .accentColor) {
                    store.togglePin(id)
                }
                IconButton(systemImage: "trash", help: "Remove \(ZoneInfo.city(id))", tint: .red) {
                    withAnimation(.snappy) { store.remove(id) }
                }
            }
            .opacity(hovering ? 1 : 0)
            .allowsHitTesting(hovering)
            #endif
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onHover { h in withAnimation(.easeOut(duration: 0.12)) { hovering = h } }
        .contextMenu {
            #if os(macOS)
            Button(store.isPinned(id) ? "Remove from Menu Bar" : "Show in Menu Bar",
                   systemImage: store.isPinned(id) ? "pin.slash" : "pin") { store.togglePin(id) }
            Divider()
            #endif
            Button("Remove \(ZoneInfo.city(id))", systemImage: "trash", role: .destructive) {
                withAnimation(.snappy) { store.remove(id) }
            }
        }
        #if os(iOS)
        .swipeActions(edge: .leading) {
            Button { store.togglePin(id) } label: { Label("Pin", systemImage: "pin") }.tint(.accentColor)
        }
        #endif
    }
}
