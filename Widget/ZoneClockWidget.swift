import SwiftUI
import WidgetKit

// MARK: - Timeline

struct ZoneEntry: TimelineEntry {
    let date: Date
    let zones: [String]
    let use24Hour: Bool
    let highlightLocal: Bool
}

struct ZoneProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> ZoneEntry {
        ZoneEntry(date: .now, zones: ZoneInfo.starterIdentifiers, use24Hour: false, highlightLocal: true)
    }

    func snapshot(for configuration: ZoneClockConfig, in context: Context) async -> ZoneEntry {
        entry(at: .now, configuration)
    }

    /// One entry per minute for the next hour, so the clocks tick over exactly on the minute.
    func timeline(for configuration: ZoneClockConfig, in context: Context) async -> Timeline<ZoneEntry> {
        let now = Date.now
        let minuteStart = Calendar.current.dateInterval(of: .minute, for: now)?.start ?? now
        var entries = [entry(at: now, configuration)]
        for i in 1...60 {
            entries.append(entry(at: minuteStart.addingTimeInterval(Double(i) * 60), configuration))
        }
        return Timeline(entries: entries, policy: .atEnd)
    }

    private func entry(at date: Date, _ config: ZoneClockConfig) -> ZoneEntry {
        let ids = (config.zones ?? []).map(\.id)
        return ZoneEntry(
            date: date,
            zones: ids.isEmpty ? ZoneInfo.starterIdentifiers : ids,
            use24Hour: config.use24Hour,
            highlightLocal: config.highlightLocal
        )
    }
}

// MARK: - Shared pieces

private struct ZoneRow: View {
    let id: String
    let date: Date
    let use24Hour: Bool
    let highlightLocal: Bool
    var compact = false

    var body: some View {
        let tz = TimeZone(identifier: id) ?? .current
        let isLocal = highlightLocal && tz.secondsFromGMT(for: date) == TimeZone.current.secondsFromGMT(for: date)
        HStack(alignment: .center, spacing: 6) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    DayNightIcon(day: ZoneInfo.isDaytime(date, in: tz))
                    Text(ZoneInfo.city(id))
                        .font(.system(compact ? .caption : .subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(isLocal ? Color.accentColor : .primary)
                        .lineLimit(1)
                }
                Text(compact ? "\(ZoneInfo.relativeDay(date, in: tz)), \(ZoneInfo.monthDay(date, in: tz))"
                             : ZoneInfo.subtitle(date, in: tz))
                    .font(.system(size: compact ? 9.5 : 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 2)
            ClockText(date: date, tz: tz, use24Hour: use24Hour, size: compact ? 17 : 22)
        }
        .minimumScaleFactor(0.7)
    }
}

private struct ClockText: View {
    let date: Date
    let tz: TimeZone
    let use24Hour: Bool
    let size: CGFloat

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 1.5) {
            Text(ZoneInfo.time(date, in: tz, use24Hour: use24Hour))
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
            let ampm = ZoneInfo.amPM(date, in: tz, use24Hour: use24Hour)
            if !ampm.isEmpty {
                Text(ampm)
                    .font(.system(size: size * 0.45, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
        .lineLimit(1)
    }
}

private struct DayNightIcon: View {
    let day: Bool
    var body: some View {
        Image(systemName: day ? "sun.max.fill" : "moon.fill")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(day ? Color.orange : Color.indigo)
            .widgetAccentable()
    }
}

// MARK: - Family layouts

struct ZoneClockView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ZoneEntry
    /// Forces a layout outside WidgetKit (used to render README screenshots).
    var familyOverride: WidgetFamily? = nil

    var body: some View {
        switch familyOverride ?? family {
        case .systemSmall: small
        case .systemMedium: medium
        #if os(iOS)
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
        #endif
        default: large
        }
    }

    private func zones(_ n: Int) -> [String] { Array(entry.zones.prefix(n)) }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(zones(3).enumerated()), id: \.offset) { i, id in
                if i > 0 { Divider().opacity(0.5).padding(.vertical, 4) }
                ZoneRow(id: id, date: entry.date, use24Hour: entry.use24Hour,
                        highlightLocal: entry.highlightLocal, compact: true)
            }
            Spacer(minLength: 0)
        }
    }

    private var medium: some View {
        let ids = zones(4)
        let cols = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        return LazyVGrid(columns: cols, alignment: .leading, spacing: 8) {
            ForEach(Array(ids.enumerated()), id: \.offset) { _, id in
                Tile(id: id, entry: entry)
            }
        }
        .frame(maxHeight: .infinity, alignment: ids.count <= 2 ? .center : .top)
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(ZoneInfo.longDate(entry.date, in: .current))
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("World Clock")
                    .font(.system(.caption2, design: .rounded).weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.bottom, 6)
            ForEach(Array(zones(6).enumerated()), id: \.offset) { i, id in
                if i > 0 { Divider().opacity(0.5) }
                VStack(spacing: 4) {
                    ZoneRow(id: id, date: entry.date, use24Hour: entry.use24Hour, highlightLocal: entry.highlightLocal)
                    DayBar(date: entry.date, tz: TimeZone(identifier: id) ?? .current, height: 3)
                }
                .padding(.vertical, 4)
            }
            Spacer(minLength: 0)
        }
    }

    #if os(iOS)
    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            ForEach(Array(zones(3).enumerated()), id: \.offset) { _, id in
                let tz = TimeZone(identifier: id) ?? .current
                HStack {
                    Text(ZoneInfo.city(id)).lineLimit(1)
                    Spacer()
                    Text(ZoneInfo.time(entry.date, in: tz, use24Hour: entry.use24Hour)
                         + (entry.use24Hour ? "" : ZoneInfo.amPM(entry.date, in: tz, use24Hour: false).lowercased()))
                        .monospacedDigit()
                        .fontWeight(.semibold)
                }
                .font(.system(size: 13, design: .rounded))
            }
        }
    }

    private var inline: some View {
        let id = entry.zones.first ?? TimeZone.current.identifier
        let tz = TimeZone(identifier: id) ?? .current
        return Text("\(ZoneInfo.city(id)) \(ZoneInfo.time(entry.date, in: tz, use24Hour: entry.use24Hour))")
    }
    #endif
}

private struct Tile: View {
    let id: String
    let entry: ZoneEntry

    var body: some View {
        let tz = TimeZone(identifier: id) ?? .current
        let isLocal = entry.highlightLocal && tz.secondsFromGMT(for: entry.date) == TimeZone.current.secondsFromGMT(for: entry.date)
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                DayNightIcon(day: ZoneInfo.isDaytime(entry.date, in: tz))
                Text(ZoneInfo.city(id))
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(isLocal ? Color.accentColor : .primary)
                    .lineLimit(1)
            }
            ClockText(date: entry.date, tz: tz, use24Hour: entry.use24Hour, size: 24)
            Text(ZoneInfo.subtitle(entry.date, in: tz))
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            DayBar(date: entry.date, tz: tz, height: 3)
                .padding(.top, 2)
        }
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Widget

struct ZoneClockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "ZoneClockWidget", intent: ZoneClockConfig.self, provider: ZoneProvider()) { entry in
            ZoneClockView(entry: entry)
                .containerBackground(for: .widget) {
                    LinearGradient(
                        colors: [Color("WidgetTop", bundle: nil), Color("WidgetBottom", bundle: nil)],
                        startPoint: .top, endPoint: .bottom
                    )
                }
        }
        .configurationDisplayName("World Clock")
        .description("Current time and date in the time zones you choose. Edit the widget to pick zones.")
        .supportedFamilies(families)
    }

    private var families: [WidgetFamily] {
        #if os(iOS)
        [.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline]
        #else
        [.systemSmall, .systemMedium, .systemLarge]
        #endif
    }
}

@main
struct ZoneClockBundle: WidgetBundle {
    var body: some Widget { ZoneClockWidget() }
}

#Preview(as: .systemMedium) {
    ZoneClockWidget()
} timeline: {
    ZoneEntry(date: .now, zones: ZoneInfo.starterIdentifiers, use24Hour: false, highlightLocal: true)
}
