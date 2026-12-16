import AppIntents
import SwiftUI

/// Lock screen text styles the user can pick in the app. The header is always smaller
/// than the train times.
enum WidgetFontStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case standard, rounded, monospaced, condensed, serif

    var id: String { rawValue }

    var name: String {
        switch self {
        case .standard: return "Standard"
        case .rounded: return "Rounded"
        case .monospaced: return "Monospaced"
        case .condensed: return "Condensed"
        case .serif: return "Serif"
        }
    }

    private func sizes(_ density: WidgetDensity) -> (header: CGFloat, body: CGFloat) {
        let compact: (header: CGFloat, body: CGFloat)
        switch self {
        case .standard, .rounded: compact = (10, 15)
        case .monospaced: compact = (9, 12)
        case .condensed: compact = (10, 16)
        case .serif: compact = (10, 14)
        }
        switch density {
        case .compact: return compact
        case .regular: return (compact.header + 1, compact.body + 3)
        case .large: return (compact.header + 1, compact.body + 5)
        }
    }

    private var design: Font.Design {
        switch self {
        case .standard, .condensed: return .default
        case .rounded: return .rounded
        case .monospaced: return .monospaced
        case .serif: return .serif
        }
    }

    func font(size: CGFloat, weight: Font.Weight = .medium) -> Font {
        let font = Font.system(size: size, weight: weight, design: design)
        return self == .condensed ? font.width(.condensed) : font.monospacedDigit()
    }

    /// Always smaller than `bodyFont`.
    func headerFont(_ density: WidgetDensity) -> Font { font(
        size: sizes(density).header,
        weight: .medium
    ) }
    func bodyFont(_ density: WidgetDensity) -> Font { font(
        size: sizes(density).body,
        weight: .medium
    ) }
    /// Station names, heavier than the times beside them: the header's station and each
    /// line's destination label.
    static let nameWeight = Font.Weight.bold
    func headerNameFont(_ density: WidgetDensity) -> Font { font(
        size: sizes(density).header,
        weight: Self.nameWeight
    ) }
    func nameFont(_ density: WidgetDensity) -> Font { font(
        size: sizes(density).body,
        weight: Self.nameWeight
    ) }

    /// The fonts for a look's Font style: names bold or not, times bold or not.
    func headerNameFont(_ style: WidgetStyle) -> Font { font(
        size: sizes(style.density).header,
        weight: style.boldStations ? Self.nameWeight : .medium
    ) }
    func nameFont(_ style: WidgetStyle) -> Font { font(
        size: sizes(style.density).body,
        weight: style.boldStations ? Self.nameWeight : .medium
    ) }
    func timesFont(_ style: WidgetStyle) -> Font { font(
        size: sizes(style.density).body,
        weight: style.boldTimes ? Self.nameWeight : .medium
    ) }

    /// The same fonts a little smaller (`scale` under 1): the Rectangle tries a line's
    /// trains this way before it drops one (the owner, 2026-12-10).
    func nameFont(_ style: WidgetStyle, scale: CGFloat) -> Font {
        font(
            size: sizes(style.density).body * scale,
            weight: style.boldStations ? Self.nameWeight : .medium
        )
    }
    func timesFont(_ style: WidgetStyle, scale: CGFloat) -> Font {
        font(
            size: sizes(style.density).body * scale,
            weight: style.boldTimes ? Self.nameWeight : .medium
        )
    }
}

extension BoardLine {
    /// For VoiceOver, where the warning sign is said in words: "To 33rd Street, small
    /// issue or short delay: 7:16 PM, 7:30 PM", or "To 33rd Street: suspended".
    var spokenText: String {
        let name = target?.name ?? label
        if status == .suspended { return "To \(name): suspended" }
        let status = delay == .none ? "" : ", \(delay.spoken)"
        return "To \(name)\(status): " + times.map(
            CompactTimes.clockWithPeriod
        ).joined(separator: ", ")
    }
}

/// Everything about how the widget looks: what a preset holds, and what "Save" writes.
struct WidgetLook: Hashable, Codable, Sendable {
    var font: WidgetFontStyle = .standard
    var style = WidgetStyle()
}

/// The order every shape's presets are offered in (the owner, 2026-12-10): Default
/// first, as a fresh install shows it, then the rest by name, A to Z.
enum PresetOrder {
    static func ordered<Preset>(
        _ presets: [Preset],
        id: KeyPath<Preset, String>,
        name: KeyPath<Preset, String>
    ) -> [Preset] {
        let first = presets.filter { $0[keyPath: id] == "default" }
        let rest = presets.filter { $0[keyPath: id] != "default" }
            .sorted { $0[keyPath: name].localizedStandardCompare(
                $1[keyPath: name]
            ) == .orderedAscending }
        return first + rest
    }
}

/// A named look the user can start from.
struct WidgetPreset: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let detail: String
    let look: WidgetLook

    static let builtIn: [WidgetPreset] = PresetOrder.ordered(all, id: \.id, name: \.name)

    /// Every preset, in any order: `builtIn` puts Default first and the rest by name.
    private static let all: [WidgetPreset] = [
        WidgetPreset(
            id: "default",
            name: "Default",
            detail: "Full times, compact",
            look: WidgetLook()
        ),
        WidgetPreset(
            id: "packed",
            name: "Packed",
            detail: "Shortened times, as many trains as fit",
            look: WidgetLook(
                font: .condensed,
                style: WidgetStyle(density: .compact, timeFormat: .short)
            )
        ),
        WidgetPreset(
            id: "large",
            name: "Large",
            detail: "Regular size, three trains a line",
            look: WidgetLook(
                font: .rounded,
                style: WidgetStyle(density: .regular, timeFormat: .short, maxTimes: 3)
            )
        ),
        WidgetPreset(
            id: "arrivals",
            name: "Next train",
            detail: "The next train and when it arrives",
            look: WidgetLook(
                font: .standard,
                style: WidgetStyle(
                    density: .regular,
                    timeFormat: .full,
                    showArrival: true,
                    maxTimes: 2
                )
            )
        ),
        WidgetPreset(
            id: "board",
            name: "Departure board",
            detail: "Monospaced, columns line up",
            look: WidgetLook(
                font: .monospaced,
                style: WidgetStyle(density: .compact, timeFormat: .short)
            )
        ),
        WidgetPreset(
            id: "timetable",
            name: "Schedule",
            detail: "Serif, like a printed schedule",
            look: WidgetLook(font: .serif, style: WidgetStyle(density: .compact, timeFormat: .full))
        ),
        WidgetPreset(
            id: "soft",
            name: "Soft",
            detail: "Rounded text, full times",
            look: WidgetLook(
                font: .rounded,
                style: WidgetStyle(density: .compact, timeFormat: .full)
            )
        ),
        WidgetPreset(
            id: "commuter",
            name: "Commuter",
            detail: "When the next train arrives, then as many as fit",
            look: WidgetLook(
                font: .condensed,
                style: WidgetStyle(density: .compact, timeFormat: .full, showArrival: true)
            )
        ),
        WidgetPreset(
            id: "nexttwo",
            name: "Next two",
            detail: "Big and rounded, only the next two trains",
            look: WidgetLook(
                font: .rounded,
                style: WidgetStyle(density: .regular, timeFormat: .full, maxTimes: 2)
            )
        ),
        WidgetPreset(
            id: "terminal",
            name: "Terminal",
            detail: "Big monospaced text, up to four trains",
            look: WidgetLook(
                font: .monospaced,
                style: WidgetStyle(density: .regular, timeFormat: .short, maxTimes: 4)
            )
        ),
        WidgetPreset(
            id: "headline",
            name: "Headline",
            detail: "Big serif text, up to three trains",
            look: WidgetLook(
                font: .serif,
                style: WidgetStyle(density: .regular, timeFormat: .short, maxTimes: 3)
            )
        ),
        WidgetPreset(
            id: "threelines",
            name: "Three lines",
            detail: "No station row, a third line of trains",
            look: WidgetLook(
                font: .standard,
                style: WidgetStyle(
                    density: .compact,
                    timeFormat: .short,
                    showsHeader: false,
                    lines: 3
                )
            )
        ),
        WidgetPreset(
            id: "countdown",
            name: "Countdown",
            detail: "Minutes until each train on both lines",
            look: WidgetLook(
                font: .standard,
                style: WidgetStyle(density: .compact, showsMinutes: true, unitStyle: .short)
            )
        ),
        WidgetPreset(
            id: "ridetime",
            name: "Ride time",
            detail: "The wait, then how long the ride is",
            look: WidgetLook(
                font: .standard,
                style: WidgetStyle(
                    density: .compact,
                    showsMinutes: true,
                    unitStyle: .short,
                    showsRide: true
                )
            )
        ),
        WidgetPreset(
            id: "myline",
            name: "My line",
            detail: "Only your first line, large",
            look: WidgetLook(
                font: .rounded,
                style: WidgetStyle(
                    density: .large,
                    timeFormat: .short,
                    maxTimes: 3,
                    lines: 1,
                    fillsRoom: false
                )
            )
        ),
        WidgetPreset(
            id: "nightowl",
            name: "Night owl",
            detail: "AM or PM after every time",
            look: WidgetLook(
                font: .standard,
                style: WidgetStyle(
                    density: .compact,
                    timeFormat: .full,
                    showsPeriod: true,
                    periodOnEvery: true
                )
            )
        ),
        // Added 2026-12-10: a combination no other preset draws.
        WidgetPreset(
            id: "boldtimes",
            name: "Bold times",
            detail: "The times as heavy as the stations",
            look: WidgetLook(
                font: .standard,
                style: WidgetStyle(density: .compact, timeFormat: .full, boldTimes: true)
            )
        ),
    ]

    static func matching(_ look: WidgetLook) -> WidgetPreset? {
        builtIn.first { $0.look == look }
    }
}

/// The refresh button in the widget header. WidgetKit reloads the widget's timeline after
/// any button intent runs, which is all a refresh needs. iOS ignores widget buttons while
/// the phone is locked.
struct RefreshBoardIntent: AppIntent {
    static var title: LocalizedStringResource = "Refresh PATH trains"
    static var isDiscoverable = false

    func perform() async throws -> some IntentResult {
        .result()
    }
}

/// Links from the widget into the app.
enum AppLink {
    static let scheme = "pathglance"

    /// Opens the list of trains from `origin` towards `target`.
    static func line(from origin: Station, to target: Station) -> URL {
        URL(string: "\(scheme)://line?from=\(origin.rawValue)&to=\(target.rawValue)")!
    }

    static func parseLine(_ url: URL) -> (origin: Station, target: Station)? {
        guard url.scheme == scheme, url.host == "line",
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        else { return nil }
        let station = { (name: String) in
            items.first { $0.name == name }?.value.flatMap(Station.init(rawValue:))
        }
        guard let origin = station("from"), let target = station("to") else { return nil }
        return (origin, target)
    }
}

enum BoardHeader {
    /// Where the header's time goes when live times could not be read.
    static let scheduleOnly = "Schedule"
    static let refreshSymbol = "arrow.clockwise"

    /// The left of the Rectangle's top row: "From J Sq", with no colon after the station.
    static func from(_ station: Station) -> String { "From \(station.shortName)" }

    /// The right of the row, before the refresh symbol: when PATH's live times were last
    /// read ("9:16 AM"), or "Schedule" when the times are the schedule's alone.
    static func updated(_ fetchedAt: Date?) -> String {
        fetchedAt.map(CompactTimes.clockWithPeriod) ?? scheduleOnly
    }
}
