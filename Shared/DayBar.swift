import SwiftUI

/// A thin 24-hour strip (midnight to midnight in that zone) shaded night, dawn, day, dusk,
/// with a dot marking the zone's current time. Lets you see at a glance where each
/// city is in its day.
struct DayBar: View {
    let date: Date
    let tz: TimeZone
    var height: CGFloat = 5

    private static let gradient = LinearGradient(
        stops: [
            .init(color: Color(red: 0.16, green: 0.18, blue: 0.42), location: 0.00),
            .init(color: Color(red: 0.20, green: 0.22, blue: 0.50), location: 0.21),
            .init(color: Color(red: 0.98, green: 0.60, blue: 0.35), location: 0.27),
            .init(color: Color(red: 0.45, green: 0.75, blue: 0.98), location: 0.35),
            .init(color: Color(red: 0.45, green: 0.75, blue: 0.98), location: 0.68),
            .init(color: Color(red: 0.98, green: 0.52, blue: 0.40), location: 0.76),
            .init(color: Color(red: 0.24, green: 0.22, blue: 0.52), location: 0.83),
            .init(color: Color(red: 0.16, green: 0.18, blue: 0.42), location: 1.00),
        ],
        startPoint: .leading, endPoint: .trailing
    )

    var body: some View {
        GeometryReader { geo in
            let width: CGFloat = geo.size.width
            let dot: CGFloat = height + 4
            let x: CGFloat = width * CGFloat(ZoneInfo.dayFraction(date, in: tz))
            let dotX: CGFloat = min(max(x - dot / 2, 0), max(width - dot, 0))
            ZStack(alignment: .leading) {
                Capsule().fill(Self.gradient).opacity(0.85)
                Circle()
                    .fill(.white)
                    .overlay(Circle().strokeBorder(.black.opacity(0.25), lineWidth: 0.5))
                    .shadow(color: .black.opacity(0.3), radius: 1, y: 0.5)
                    .frame(width: dot, height: dot)
                    .offset(x: dotX)
            }
            .frame(height: height + 4)
        }
        .frame(height: height + 4)
        .accessibilityHidden(true)
    }
}
