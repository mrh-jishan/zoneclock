import AppIntents
import WidgetKit

/// A time zone the widget can show, picked from the widget's "Edit Widget" screen.
struct ZoneEntity: AppEntity, Identifiable, Hashable {
    let id: String

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Time Zone"
    static var defaultQuery = ZoneQuery()

    var displayRepresentation: DisplayRepresentation {
        let tz = TimeZone(identifier: id)
        let subtitle = [ZoneInfo.region(id), tz.map { ZoneInfo.gmtOffset($0) } ?? ""]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
        return DisplayRepresentation(title: "\(ZoneInfo.city(id))", subtitle: "\(subtitle)")
    }
}

struct ZoneQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [ZoneEntity] {
        identifiers.filter { TimeZone(identifier: $0) != nil }.map(ZoneEntity.init)
    }

    /// Search by city, region, zone name ("Pacific Time") or abbreviation ("PST").
    func entities(matching string: String) async throws -> [ZoneEntity] {
        let q = string.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return try await suggestedEntities() }
        let abbrevMatch = TimeZone(abbreviation: q.uppercased())?.identifier
        return ZoneInfo.allIdentifiers.filter { id in
            if id == abbrevMatch { return true }
            return id.lowercased().replacingOccurrences(of: "_", with: " ").contains(q)
                || ZoneInfo.zoneName(id).lowercased().contains(q)
        }
        .map(ZoneEntity.init)
    }

    func suggestedEntities() async throws -> [ZoneEntity] {
        var ids = ZoneInfo.starterIdentifiers
        for id in ZoneInfo.allIdentifiers where !ids.contains(id) { ids.append(id) }
        return ids.map(ZoneEntity.init)
    }

    func defaultResult() async -> ZoneEntity? { ZoneEntity(id: TimeZone.current.identifier) }
}

struct ZoneClockConfig: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "World Clock"
    static var description = IntentDescription("Choose the time zones to show. Search by city, country region or abbreviation (PST, CET).")

    @Parameter(title: "Time Zones")
    var zones: [ZoneEntity]?

    @Parameter(title: "24-Hour Clock", default: false)
    var use24Hour: Bool

    @Parameter(title: "Highlight My Local Time", default: true)
    var highlightLocal: Bool

    static var parameterSummary: some ParameterSummary {
        Summary {
            \.$zones
            \.$use24Hour
            \.$highlightLocal
        }
    }

    init() {}
}
