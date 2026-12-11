import Foundation

/// What the rider last chose on each screen, kept between launches so the app opens the
/// way it was left: the main tab, the segment showing on each screen, and one row of
/// Settings that opens in place.
///
/// One value under one key (`key`), so Restore defaults clears it by removing that key.
/// It holds only choices of *where to look*. Choices of *how things look* have their own
/// keys and were kept before this existed (the Trains look, the Issues list or diagram,
/// folded sections, the Live switch); `AppModel` owns those.
///
/// Everything is stored as plain strings and read forgivingly: a value this build does
/// not know reads as "nothing remembered", and the screen shows its default.
struct RememberedChoices: Codable, Equatable {
    static let key = "rememberedChoices"

    private var tabName: String?
    private var shapeName: String?
    private var issueTabName: String?
    /// The destination last looked at from each station, by the stations' ids.
    private var targets: [String: String] = [:]
    /// "Muted issues", in Settings, is open.
    var showsMutedIssues = false

    init() {}

    // Each field is read on its own: one that cannot be read leaves the others.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        tabName = try? values.decode(String.self, forKey: .tabName)
        shapeName = try? values.decode(String.self, forKey: .shapeName)
        issueTabName = try? values.decode(String.self, forKey: .issueTabName)
        targets = (try? values.decode([String: String].self, forKey: .targets)) ?? [:]
        showsMutedIssues = (try? values.decode(Bool.self, forKey: .showsMutedIssues)) ?? false
    }

    /// The main tab last showing. Trains until one is remembered.
    var tab: AppTab {
        get { tabName.flatMap(AppTab.init(rawValue:)) ?? .trains }
        set { tabName = newValue.rawValue }
    }

    /// The shape last showing on the Widget tab. Rectangle until one is remembered.
    var widgetShape: WidgetShape {
        get { shapeName.flatMap(WidgetShape.init(rawValue:)) ?? .rectangle }
        set { shapeName = newValue.rawValue }
    }

    /// The line last showing on the Issues tab; `nil` is the first line in the rider's order.
    var issueTab: IssueTab? {
        get { issueTabName.flatMap(IssueTab.init(rawValue:)) }
        set { issueTabName = newValue?.rawValue }
    }

    /// The destination last looked at from `origin`: each station remembers its own, so
    /// the one taken from Journal Square is not offered at World Trade Center.
    func target(from origin: Station) -> Station? {
        targets[origin.rawValue].flatMap(Station.init(rawValue:))
    }

    mutating func setTarget(_ target: Station?, from origin: Station) {
        targets[origin.rawValue] = target?.rawValue
    }

    /// What was stored. `forgets` ("-forgetChoices YES", for UI tests and screenshots)
    /// reads as nothing remembered, whatever is stored.
    static func load(from defaults: UserDefaults, forgets: Bool = false) -> RememberedChoices {
        guard !forgets, let data = defaults.data(forKey: key), let stored = try? JSONDecoder().decode(RememberedChoices.self, from: data) else {
            return RememberedChoices()
        }
        return stored
    }

    func save(to defaults: UserDefaults) {
        defaults.set(try? JSONEncoder().encode(self), forKey: RememberedChoices.key)
    }

    /// The tab the app opens on: the one a launch argument names ("-startTab issues"),
    /// else the one remembered.
    static func startTab(argument: String?, remembered: AppTab) -> AppTab {
        switch argument {
        case "trains": return .trains
        case "issues": return .issues
        case "settings", "widget": return .widget
        default: return remembered
        }
    }
}
