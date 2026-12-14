import Foundation

/// Helpers for turning time zone identifiers into friendly labels and formatted times.
enum ZoneInfo {
    static let defaultIdentifiers = [
        "America/New_York", "Europe/London", "Asia/Dhaka", "Asia/Tokyo",
        "America/Los_Angeles", "Asia/Dubai", "Australia/Sydney", "Europe/Paris",
    ]

    /// Every known zone, sorted by city name. Computed once.
    static let allIdentifiers: [String] = TimeZone.knownTimeZoneIdentifiers
        .filter { $0.contains("/") && !$0.hasPrefix("Etc/") }
        .sorted { city($0) < city($1) }

    /// The zones shown when nothing has been configured yet: local time first, then the defaults.
    static var starterIdentifiers: [String] {
        var ids = [TimeZone.current.identifier]
        for id in defaultIdentifiers where !ids.contains(id) { ids.append(id) }
        return ids
    }

    static func city(_ id: String) -> String {
        let last = id.split(separator: "/").last.map(String.init) ?? id
        return last.replacingOccurrences(of: "_", with: " ")
    }

    /// Short label for tight spaces like the menu bar: "NY", "LA", "KL", "LON", "TOK".
    static func shortCode(_ id: String) -> String {
        let words = city(id).split(separator: " ").filter { $0.first?.isLetter == true }
        if words.count > 1 { return words.compactMap(\.first).map(String.init).joined().uppercased() }
        return String(city(id).prefix(3)).uppercased()
    }

    static func region(_ id: String) -> String {
        let parts = id.split(separator: "/")
        guard parts.count > 1 else { return "" }
        return parts.dropLast().joined(separator: " / ").replacingOccurrences(of: "_", with: " ")
    }

    static func zoneName(_ id: String) -> String {
        TimeZone(identifier: id)?.localizedName(for: .generic, locale: .current) ?? id
    }

    /// "GMT+5:30" style offset.
    static func gmtOffset(_ tz: TimeZone, at date: Date = .now) -> String {
        let secs = tz.secondsFromGMT(for: date)
        if secs == 0 { return "GMT" }
        return "GMT" + signedHoursMinutes(secs)
    }

    /// Offset relative to the device's own zone, e.g. "+10h", "-4h 30m" or "Local".
    static func relativeOffset(_ tz: TimeZone, at date: Date = .now) -> String {
        let diff = tz.secondsFromGMT(for: date) - TimeZone.current.secondsFromGMT(for: date)
        if diff == 0 { return "Same time" }
        let sign = diff > 0 ? "+" : "-"
        let h = abs(diff) / 3600, m = (abs(diff) % 3600) / 60
        return m == 0 ? "\(sign)\(h)h" : "\(sign)\(h)h \(m)m"
    }

    private static func signedHoursMinutes(_ secs: Int) -> String {
        let sign = secs >= 0 ? "+" : "-"
        let h = abs(secs) / 3600, m = (abs(secs) % 3600) / 60
        return m == 0 ? "\(sign)\(h)" : "\(sign)\(h):\(String(format: "%02d", m))"
    }

    // MARK: Formatting

    private static var cache: [String: DateFormatter] = [:]
    private static let lock = NSLock()

    private static func formatter(_ key: String, _ tz: TimeZone, build: (DateFormatter) -> Void) -> DateFormatter {
        lock.lock(); defer { lock.unlock() }
        let k = key + "|" + tz.identifier
        if let f = cache[k] { return f }
        let f = DateFormatter()
        f.locale = .current
        f.timeZone = tz
        build(f)
        cache[k] = f
        return f
    }

    /// "3:45" (12h) or "15:45" (24h).
    static func time(_ date: Date, in tz: TimeZone, use24Hour: Bool) -> String {
        formatter(use24Hour ? "HH:mm" : "h:mm", tz) { $0.dateFormat = use24Hour ? "HH:mm" : "h:mm" }.string(from: date)
    }

    /// "PM" / "AM", empty in 24h mode.
    static func amPM(_ date: Date, in tz: TimeZone, use24Hour: Bool) -> String {
        guard !use24Hour else { return "" }
        return formatter("a", tz) { $0.dateFormat = "a" }.string(from: date)
    }

    /// "Mon, Dec 14" localized.
    static func shortDate(_ date: Date, in tz: TimeZone) -> String {
        formatter("EEEMMMd", tz) { $0.setLocalizedDateFormatFromTemplate("EEEMMMd") }.string(from: date)
    }

    /// "Monday, December 14, 2026" localized.
    static func longDate(_ date: Date, in tz: TimeZone) -> String {
        formatter("EEEEMMMMdy", tz) { $0.setLocalizedDateFormatFromTemplate("EEEEMMMMdy") }.string(from: date)
    }

    /// "Today", "Tomorrow" or "Yesterday" relative to the device's own calendar day.
    static func relativeDay(_ date: Date, in tz: TimeZone) -> String {
        // Read the calendar date in each zone, then compare those dates as plain days in UTC.
        var utc = Calendar(identifier: .gregorian); utc.timeZone = TimeZone(identifier: "UTC")!
        func ymd(_ zone: TimeZone) -> Date? {
            var cal = Calendar(identifier: .gregorian); cal.timeZone = zone
            return utc.date(from: cal.dateComponents([.year, .month, .day], from: date))
        }
        guard let there = ymd(tz), let here = ymd(.current) else { return "" }
        let diff = utc.dateComponents([.day], from: here, to: there).day ?? 0
        switch diff {
        case 0: return "Today"
        case 1: return "Tomorrow"
        case -1: return "Yesterday"
        default: return diff > 0 ? "+\(diff) days" : "\(diff) days"
        }
    }

    /// "Dec 14" localized.
    static func monthDay(_ date: Date, in tz: TimeZone) -> String {
        formatter("MMMd", tz) { $0.setLocalizedDateFormatFromTemplate("MMMd") }.string(from: date)
    }

    /// "Today, Dec 14 · -13h" (or "Same time" for zones matching the device).
    static func subtitle(_ date: Date, in tz: TimeZone) -> String {
        "\(relativeDay(date, in: tz)), \(monthDay(date, in: tz)) · \(relativeOffset(tz, at: date))"
    }

    /// How far through its own day the zone is, 0...1.
    static func dayFraction(_ date: Date, in tz: TimeZone) -> Double {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = tz
        let c = cal.dateComponents([.hour, .minute], from: date)
        return (Double(c.hour ?? 0) * 60 + Double(c.minute ?? 0)) / 1440
    }

    static func hour(_ date: Date, in tz: TimeZone) -> Int {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        return cal.component(.hour, from: date)
    }

    static func isDaytime(_ date: Date, in tz: TimeZone) -> Bool {
        (6..<18).contains(hour(date, in: tz))
    }

    /// Whether the clock reads true 24h based on the device's locale (used as a default).
    static var localeUses24Hour: Bool {
        let fmt = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current) ?? ""
        return !fmt.contains("a")
    }
}
