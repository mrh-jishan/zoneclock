#if os(macOS)
import ServiceManagement
import SwiftUI

/// The panel that drops down from the menu bar clocks.
struct MenuBarPanel: View {
    @EnvironmentObject private var store: ZoneStore
    var close: () -> Void = {}
    @State private var travelMinutes: Double = 0
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var showSettings = false

    var body: some View {
        TimelineView(.everyMinute) { context in
            let date = context.date.addingTimeInterval(travelMinutes * 60)
            VStack(alignment: .leading, spacing: 0) {
                HeroClock(date: date, use24Hour: store.use24Hour, compact: true, traveling: travelMinutes != 0)
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 10)

                Divider()

                ScrollView {
                    VStack(spacing: 0) {
                        if store.ids.isEmpty {
                            Text("No time zones yet. Open ZoneClock to add some.")
                                .font(.callout).foregroundStyle(.secondary)
                                .padding(16)
                        }
                        ForEach(store.ids, id: \.self) { id in
                            PanelRow(id: id, date: date, traveling: travelMinutes != 0)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .frame(maxHeight: 380)
                .fixedSize(horizontal: false, vertical: true)

                Divider()

                TimeTravelControl(minutes: $travelMinutes, compact: true)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)

                Divider()

                settings

                Divider()

                HStack(spacing: 4) {
                    PanelButton(title: "Open ZoneClock", systemImage: "macwindow") {
                        close()
                        MainWindow.show()
                    }
                    Spacer()
                    PanelButton(title: "Quit", systemImage: "power") { NSApp.terminate(nil) }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
            }
        }
        .frame(width: 330)
    }

    private var settings: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.snappy) { showSettings.toggle() }
            } label: {
                HStack {
                    Text("Settings").font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(showSettings ? 90 : 0))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showSettings {
                VStack(spacing: 9) {
                    SwitchRow(title: "Menu bar icon only", isOn: $store.menuBarIconOnly)
                    if !store.menuBarIconOnly {
                        SwitchRow(title: "Group clocks into one item", isOn: $store.menuBarGrouped)
                    }
                    SwitchRow(title: "24-hour clock", isOn: $store.use24Hour)
                    SwitchRow(title: "Show in Dock", isOn: $store.showInDock)
                    SwitchRow(title: "Open at login", isOn: $launchAtLogin)
                        .onChange(of: launchAtLogin) { _, on in
                            do {
                                if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                            } catch {
                                launchAtLogin = SMAppService.mainApp.status == .enabled
                            }
                        }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
                .transition(.opacity)
            }
        }
    }
}

private struct SwitchRow: View {
    let title: String
    @Binding var isOn: Bool
    var body: some View {
        HStack {
            Text(title).font(.system(size: 13))
            Spacer()
            Toggle(title, isOn: $isOn).toggleStyle(.switch).labelsHidden().controlSize(.mini)
        }
    }
}

private struct PanelRow: View {
    @EnvironmentObject private var store: ZoneStore
    let id: String
    let date: Date
    let traveling: Bool
    @State private var hovering = false

    var body: some View {
        ZoneClockRow(id: id, date: date, use24Hour: store.use24Hour,
                     pinned: store.isPinned(id) && !store.menuBarIconOnly, compact: true, traveling: traveling) {
            if !store.menuBarIconOnly {
                IconButton(systemImage: store.isPinned(id) ? "pin.slash" : "pin",
                           help: store.isPinned(id) ? "Remove from menu bar" : "Show in menu bar",
                           tint: .accentColor) {
                    store.togglePin(id)
                }
                .opacity(hovering ? 1 : 0)
                .allowsHitTesting(hovering)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(.primary.opacity(hovering ? 0.06 : 0))
        )
        .padding(.horizontal, 6)
        .contentShape(Rectangle())
        .onHover { h in withAnimation(.easeOut(duration: 0.12)) { hovering = h } }
    }
}

/// Menu-style button with a hover highlight; always looks enabled, even in a non-key panel.
private struct PanelButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.system(size: 13))
                .foregroundStyle(.primary)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(.primary.opacity(hovering ? 0.08 : 0))
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}
#endif
