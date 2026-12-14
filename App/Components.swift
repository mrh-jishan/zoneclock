import SwiftUI

/// Big-number time with a small AM/PM, used everywhere a clock is shown.
struct TimeText: View {
    let date: Date
    let tz: TimeZone
    let use24Hour: Bool
    var size: CGFloat = 28
    var weight: Font.Weight = .medium
    var highlighted = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(ZoneInfo.time(date, in: tz, use24Hour: use24Hour))
                .font(.system(size: size, weight: weight, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(highlighted ? Color.accentColor : .primary)
            let ampm = ZoneInfo.amPM(date, in: tz, use24Hour: use24Hour)
            if !ampm.isEmpty {
                Text(ampm)
                    .font(.system(size: max(size * 0.4, 10), weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
        .lineLimit(1)
        .fixedSize()
    }
}

/// One city: name, relative date and offset, its time, and a day bar underneath.
/// `accessory` sits between the text and the time (used for hover actions).
struct ZoneClockRow<Accessory: View>: View {
    let id: String
    let date: Date
    let use24Hour: Bool
    var pinned = false
    var compact = false
    @ViewBuilder var accessory: () -> Accessory

    var body: some View {
        let tz = TimeZone(identifier: id) ?? .current
        let isLocal = tz.secondsFromGMT(for: date) == TimeZone.current.secondsFromGMT(for: date)
        VStack(alignment: .leading, spacing: compact ? 5 : 7) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text(ZoneInfo.city(id))
                            .font(.system(size: compact ? 13 : 15, weight: .semibold))
                            .lineLimit(1)
                        if isLocal { Badge(text: "LOCAL") }
                        if pinned {
                            Image(systemName: "pin.fill")
                                .font(.system(size: 9, weight: .bold))
                                .rotationEffect(.degrees(45))
                                .foregroundStyle(.tint)
                                .help("Shown in the menu bar")
                        }
                    }
                    Text(ZoneInfo.subtitle(date, in: tz))
                        .font(.system(size: compact ? 11 : 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                accessory()
                TimeText(date: date, tz: tz, use24Hour: use24Hour,
                         size: compact ? 20 : 28)
            }
            DayBar(date: date, tz: tz, height: compact ? 3 : 4)
        }
        .accessibilityElement(children: .combine)
    }
}

extension ZoneClockRow where Accessory == EmptyView {
    init(id: String, date: Date, use24Hour: Bool, pinned: Bool = false, compact: Bool = false) {
        self.init(id: id, date: date, use24Hour: use24Hour, pinned: pinned, compact: compact) { EmptyView() }
    }
}

struct Badge: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 8.5, weight: .bold))
            .tracking(0.5)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .foregroundStyle(.tint)
            .background(Color.accentColor.opacity(0.15), in: Capsule())
    }
}

/// The local time, large, at the top of the window and the menu bar panel.
struct HeroClock: View {
    let date: Date
    let use24Hour: Bool
    var compact = false

    var body: some View {
        let tz = TimeZone.current
        VStack(alignment: .leading, spacing: compact ? 0 : 2) {
            Text("\(ZoneInfo.city(tz.identifier)) · Local Time".uppercased())
                .font(.system(size: compact ? 10 : 11, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(.secondary)
            TimeText(date: date, tz: tz, use24Hour: use24Hour,
                     size: compact ? 34 : 54, weight: .light)
            Text(ZoneInfo.longDate(date, in: tz))
                .font(.system(size: compact ? 12 : 14))
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Small round icon button that brightens on hover (macOS) – used for row actions.
struct IconButton: View {
    let systemImage: String
    let help: String
    var tint: Color = .secondary
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(hovering ? tint : .secondary)
                .frame(width: 24, height: 24)
                .background(Circle().fill(.primary.opacity(hovering ? 0.10 : 0.05)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(help)
        .accessibilityLabel(help)
    }
}
