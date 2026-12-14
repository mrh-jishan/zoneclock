import SwiftUI

/// 24 small blocks, one per hour of the zone's day (midnight to midnight):
/// dark = night, orange = morning/evening, blue = 9-5 working hours.
/// The current hour is shown as a sun or moon badge, so you can see at a glance
/// where each city is in its day and whether people there are at work.
struct DayBar: View {
    let date: Date
    let tz: TimeZone
    /// Base size: 4 in the app, 3 in compact places (panel, widget).
    var height: CGFloat = 4

    private static let night = Color(red: 0.13, green: 0.15, blue: 0.36)
    private static let twilight = Color(red: 0.96, green: 0.56, blue: 0.36)
    private static let day = Color(red: 0.47, green: 0.76, blue: 0.98)

    private static func color(_ hour: Int) -> Color {
        if (9..<17).contains(hour) { return day }
        if (6..<9).contains(hour) || (17..<20).contains(hour) { return twilight.opacity(0.85) }
        return night.opacity(0.75)
    }

    var body: some View {
        let now = ZoneInfo.hour(date, in: tz)
        let isDay = ZoneInfo.isDaytime(date, in: tz)
        let badge: CGFloat = height * 4
        let block: CGFloat = height + 3
        HStack(spacing: height >= 4 ? 2 : 1.5) {
            ForEach(0..<24, id: \.self) { h in
                if h == now {
                    SunMoonBadge(day: isDay, size: badge)
                        .frame(maxWidth: .infinity)
                } else {
                    RoundedRectangle(cornerRadius: block * 0.3, style: .continuous)
                        .fill(Self.color(h))
                        .frame(height: block)
                }
            }
        }
        .frame(height: badge)
        .accessibilityHidden(true)
    }
}

/// Round sun (day) or moon (night) marker.
struct SunMoonBadge: View {
    let day: Bool
    var size: CGFloat = 16

    var body: some View {
        Image(systemName: day ? "sun.max.fill" : "moon.fill")
            .font(.system(size: size * 0.58, weight: .bold))
            .foregroundStyle(day ? Color.orange : Color(red: 0.85, green: 0.85, blue: 1))
            .frame(width: size, height: size)
            .background(Circle().fill(day ? Color.white : Color(red: 0.2, green: 0.22, blue: 0.45)))
            .overlay(Circle().strokeBorder(.black.opacity(0.15), lineWidth: 0.5))
            .shadow(color: .black.opacity(0.25), radius: 1.5, y: 0.5)
            .fixedSize()
    }
}
