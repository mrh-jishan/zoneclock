import SwiftUI

/// Searchable list of every time zone, showing each one's current time.
struct ZonePicker: View {
    let existing: Set<String>
    let onPick: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: ZoneStore
    @State private var query = ""

    private static let popular = [
        "America/New_York", "America/Los_Angeles", "America/Chicago", "Europe/London", "Europe/Paris",
        "Europe/Berlin", "Asia/Dubai", "Asia/Kolkata", "Asia/Dhaka", "Asia/Singapore",
        "Asia/Tokyo", "Asia/Shanghai", "Australia/Sydney", "America/Sao_Paulo",
    ]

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
            TimelineView(.everyMinute) { context in
                List {
                    if query.isEmpty {
                        Section("Popular") {
                            ForEach(Self.popular, id: \.self) { row($0, context.date) }
                        }
                    }
                    Section(query.isEmpty ? "All Time Zones" : "\(results.count) Results") {
                        ForEach(results, id: \.self) { row($0, context.date) }
                    }
                }
                .overlay {
                    if results.isEmpty {
                        ContentUnavailableView.search(text: query)
                    }
                }
            }
            .searchable(text: $query, prompt: "City, region or abbreviation (PST)")
            .navigationTitle("Add Time Zone")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
            }
        }
        #if os(macOS)
        .frame(width: 440, height: 560)
        #endif
    }

    private func row(_ id: String, _ date: Date) -> some View {
        let added = existing.contains(id)
        let tz = TimeZone(identifier: id) ?? .current
        return Button {
            onPick(id)
            dismiss()
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ZoneInfo.city(id)).font(.system(size: 13, weight: .semibold)).foregroundStyle(.primary)
                    Text("\(ZoneInfo.region(id)) · \(ZoneInfo.zoneName(id))")
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    TimeText(date: date, tz: tz, use24Hour: store.use24Hour, size: 15)
                    Text(ZoneInfo.relativeOffset(tz, at: date)).font(.caption2).foregroundStyle(.secondary)
                }
                Image(systemName: added ? "checkmark.circle.fill" : "plus.circle")
                    .font(.system(size: 16))
                    .foregroundStyle(added ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                    .frame(width: 20)
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(added)
        .opacity(added ? 0.6 : 1)
    }
}
