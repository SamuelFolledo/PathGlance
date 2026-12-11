import SwiftUI
import os
import Combine
import WidgetKit
import BackgroundTasks

enum AppTab: Hashable {
    case trains, issues, widget
}

/// How builds before per-preset edits stored their one custom look.
struct OldCustomPreset<Look: Codable>: Codable {
    var look: Look
    var savedAt = Date()
}

@MainActor
final class AppModel: ObservableObject {
    nonisolated static let refreshTaskID = "com.samuelfolledo.PathGlance.refresh"
    /// How far the Trains tab reaches either side of today.
    nonisolated static let daysBack = 7
    nonisolated static let daysAhead = 14

    /// The text sizes the layouts are made for, smallest first.
    static let textSizes: [DynamicTypeSize] = [.small, .medium, .large, .xLarge, .xxLarge, .xxxLarge, .accessibility1]
    nonisolated static let textSizeOffsets = -3...3

    /// The size the app draws at: the phone's own size, moved by the user's offset
    /// (zero is exactly the phone's size), kept within the sizes the layouts are made for.
    nonisolated static func textSize(system: DynamicTypeSize, offset: Int) -> DynamicTypeSize {
        let all = DynamicTypeSize.allCases
        let sizes: [DynamicTypeSize] = [.small, .medium, .large, .xLarge, .xxLarge, .xxxLarge, .accessibility1]
        let lowest = all.firstIndex(of: sizes[0]) ?? 0
        let highest = all.firstIndex(of: sizes[sizes.count - 1]) ?? all.count - 1
        let start = min(max(all.firstIndex(of: system) ?? lowest, lowest), highest)
        return all[min(max(start + offset, lowest), highest)]
    }

    /// "Phone size", "+1", "−2": the offset as the Settings sheet names it.
    nonisolated static func textSizeName(offset: Int) -> String {
        offset == 0 ? "Phone size" : (offset > 0 ? "+\(offset)" : "−\(-offset)")
    }

    /// Under "Back to phone size": where the app's text stands against the phone's.
    nonisolated static func textSizeDetail(offset: Int) -> String {
        guard offset != 0 else { return "The app is at your phone's text size." }
        let steps = abs(offset) == 1 ? "One step" : "\(abs(offset)) steps"
        return "\(steps) \(offset > 0 ? "larger" : "smaller") than your phone's text size."
    }

    @Published private(set) var schedule: ScheduleData? {
        didSet { if FirstLoad.isUsable(schedule, now: Date()) { endFirstLoad() } }
    }
    @Published private(set) var issues = IssueLog()
    @Published private(set) var isImporting = false
    /// Whether the app opened on the loading screen (`FirstLoad`): no usable schedule on
    /// the phone, or "-showLoadingScreen" on the command line.
    private(set) var startsWithLoadingScreen = false
    /// When the loading screen's wait ended: a usable schedule arrived, the first download
    /// ended without one, or an old schedule waited its longest. `nil` while it goes on. The screen goes once its train has left.
    @Published private(set) var firstLoadEndedAt: Date?

    private func endFirstLoad() {
        guard startsWithLoadingScreen, firstLoadEndedAt == nil, !FirstLoad.isForced(UserDefaults.standard) else { return }
        firstLoadEndedAt = Date()
    }
    @Published var errorMessage: String?

    // MARK: Navigation

    @Published private(set) var tab: AppTab = .trains
    /// Goes up when the tab already showing is tapped again: its list returns to the top
    /// and any sheet over it closes.
    @Published private(set) var resetCount: [AppTab: Int] = [:]

    // What the Trains tab is showing.
    /// Set when a widget line is tapped while the widget is at another station than the
    /// app would pick. Cleared as soon as the user chooses a station.
    @Published private(set) var visitingStation: Station?
    @Published var browseTarget: Station?
    /// Train lists already worked out, reused when switching back and forth.
    let trainLists = TrainListCache()
    /// The time at the top of the train list. Every destination's list keeps to it, so
    /// switching destination stays on the same day and hour.
    @Published var listAnchor = Date()
    /// Goes up when the lists should move to `listAnchor` (a jump to a date, back to now).
    @Published private(set) var jumpCount = 0
    /// Goes up when the station list, where stops are starred, should open.
    @Published private(set) var favoritesRequests = 0

    // MARK: Preferences

    @Published var manualStation: Station? {
        didSet { SharedStore.manualStation = manualStation; reloadWidgets() }
    }

    /// Live arrivals are always used: the first train or two on each line is PATH's prediction.
    let useRealtime = true

    /// Kinds of issue that are silenced: listed, but not counted and not on the widget.
    @Published var mutedKinds: Set<IssueKind> {
        didSet { SharedStore.mutedKinds = mutedKinds; reloadWidgets() }
    }

    /// Steps added to (or taken from) the phone's text size across the app. 0 follows
    /// the phone.
    @Published var textSizeOffset: Int {
        didSet { UserDefaults.standard.set(textSizeOffset, forKey: "textSizeOffset") }
    }

    /// A question waiting for the user's answer (`ask`).
    @Published var guide: Guide?

    /// The sheet open over the tabs, when it is one that more than one tab opens.
    @Published var popup: AppPopup?

    /// Opens a sheet that more than one tab shows, over whichever tab asked.
    func present(_ popup: AppPopup) {
        self.popup = popup
    }

    /// The legend on the Widget tab has been closed with its X. It stays away until
    /// "Restore defaults", or "Widget legend" under About, brings it back.
    @Published var legendHidden: Bool {
        didSet { UserDefaults.standard.set(legendHidden, forKey: "widgetLegendHidden") }
    }

    /// The Widget tab's previews draw what this phone's widgets would show right now.
    /// Off, which is how it starts, they draw `SampleBoard`: fixed trains that show each
    /// preset as it is built. It only ever changes the in-app previews: the widgets on the
    /// lock screen always draw live data.
    @Published var showsLiveData: Bool {
        didSet { UserDefaults.standard.set(showsLiveData, forKey: "widgetPreviewLive") }
    }

    // MARK: Widget look

    /// The look being edited in the Widget tab. The widget itself keeps `savedLook`
    /// until Save is tapped.
    @Published var look: WidgetLook
    /// What the widget is drawing with.
    @Published private(set) var savedLook: WidgetLook
    /// The rectangle preset showing in the carousel. The widget keeps `presets.selected`
    /// until Save is tapped.
    @Published private(set) var presetID: String
    /// The rectangle preset the widget is on, and the edits saved to each preset.
    @Published private(set) var presets: PresetBook<WidgetLook> {
        didSet { AppModel.store(presets, id: "widgetPresetID", edits: "widgetPresetEdits") }
    }

    var fontStyle: WidgetFontStyle {
        get { look.font }
        set { look.font = newValue }
    }

    var widgetStyle: WidgetStyle {
        get { look.style }
        set { look.style = newValue }
    }

    /// The same four for the round widget. Each shape has its own presets and edits.
    @Published var roundLook: RoundLook
    @Published private(set) var savedRoundLook: RoundLook
    @Published private(set) var roundPresetID: String
    @Published private(set) var roundPresets: PresetBook<RoundLook> {
        didSet { AppModel.store(roundPresets, id: "roundPresetID", edits: "roundPresetEdits") }
    }

    /// The line the round widget follows, as it is being edited. `nil` is the first
    /// line shown. Like the look, it reaches the widget on Save.
    @Published var roundLine: Station?
    @Published private(set) var savedRoundLine: Station?

    /// And for the inline widget.
    @Published var inlineLook: InlineLook
    @Published private(set) var savedInlineLook: InlineLook
    @Published private(set) var inlinePresetID: String
    @Published private(set) var inlinePresets: PresetBook<InlineLook> {
        didSet { AppModel.store(inlinePresets, id: "inlinePresetID", edits: "inlinePresetEdits") }
    }

    /// The line the inline widget follows, as it is being edited. `nil` is the first line shown.
    @Published var inlineLine: Station?
    @Published private(set) var savedInlineLine: Station?

    var hasUnsavedLook: Bool {
        look != savedLook || roundLook != savedRoundLook || inlineLook != savedInlineLook
            || presetID != presets.selected || roundPresetID != roundPresets.selected || inlinePresetID != inlinePresets.selected
            || roundLine != savedRoundLine || inlineLine != savedInlineLine
    }

    /// The preset in hand for `shape`.
    func presetID(_ shape: WidgetShape) -> String {
        switch shape {
        case .rectangle: return presetID
        case .round: return roundPresetID
        case .inline: return inlinePresetID
        }
    }

    private static func store<Look>(_ book: PresetBook<Look>, id: String, edits: String) {
        UserDefaults.standard.set(book.selected, forKey: id)
        UserDefaults.standard.set(try? JSONEncoder().encode(book.edits), forKey: edits)
    }

    private static func storedEdits<Look: Codable>(_ key: String) -> [String: Look] {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode([String: Look].self, from: $0) } ?? [:]
    }

    /// The custom look an older build kept under `key`, wrapped with the date it was saved.
    private static func oldCustom<Look: Codable>(_ key: String) -> Look? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(OldCustomPreset<Look>.self, from: $0) }?.look
    }

    private static func builtInLook(_ id: String) -> WidgetLook {
        WidgetPreset.builtIn.first { $0.id == id }?.look ?? WidgetLook()
    }

    private static func builtInRoundLook(_ id: String) -> RoundLook {
        RoundPreset.builtIn.first { $0.id == id }?.look ?? RoundLook()
    }

    /// What a rectangle preset looks like now: the one in hand as it is being edited,
    /// any other with the edits last saved to it.
    func look(forPreset id: String) -> WidgetLook {
        id == presetID ? look : presets.look(id, builtIn: AppModel.builtInLook(id))
    }

    func roundLook(forPreset id: String) -> RoundLook {
        id == roundPresetID ? roundLook : roundPresets.look(id, builtIn: AppModel.builtInRoundLook(id))
    }

    private static func builtInInlineLook(_ id: String) -> InlineLook {
        InlinePreset.builtIn.first { $0.id == id }?.look ?? InlineLook()
    }

    func inlineLook(forPreset id: String) -> InlineLook {
        id == inlinePresetID ? inlineLook : inlinePresets.look(id, builtIn: AppModel.builtInInlineLook(id))
    }

    /// Whether a preset differs from the way it is built.
    func isEdited(preset id: String, shape: WidgetShape) -> Bool {
        switch shape {
        case .rectangle: return look(forPreset: id) != AppModel.builtInLook(id)
        case .round: return roundLook(forPreset: id) != AppModel.builtInRoundLook(id)
        case .inline: return inlineLook(forPreset: id) != AppModel.builtInInlineLook(id)
        }
    }

    /// Turns the carousel to another preset. Edits to the one left behind that were not
    /// saved are dropped: it goes back to how it was last saved.
    func selectPreset(_ id: String, shape: WidgetShape) {
        switch shape {
        case .rectangle:
            guard id != presetID, WidgetPreset.builtIn.contains(where: { $0.id == id }) else { return }
            presetID = id
            look = presets.look(id, builtIn: AppModel.builtInLook(id))
        case .round:
            guard id != roundPresetID, RoundPreset.builtIn.contains(where: { $0.id == id }) else { return }
            roundPresetID = id
            roundLook = roundPresets.look(id, builtIn: AppModel.builtInRoundLook(id))
        case .inline:
            guard id != inlinePresetID, InlinePreset.builtIn.contains(where: { $0.id == id }) else { return }
            inlinePresetID = id
            inlineLook = inlinePresets.look(id, builtIn: AppModel.builtInInlineLook(id))
        }
    }

    /// Whether the preset in hand has anything to restore.
    func canRestorePreset(_ shape: WidgetShape) -> Bool {
        isEdited(preset: presetID(shape), shape: shape)
    }

    /// Puts the preset in hand back to how it is built. Like any other edit, it reaches
    /// the widget on Save and is undone by Cancel.
    func restorePreset(_ shape: WidgetShape) {
        switch shape {
        case .rectangle: look = AppModel.builtInLook(presetID)
        case .round: roundLook = AppModel.builtInRoundLook(roundPresetID)
        case .inline: inlineLook = AppModel.builtInInlineLook(inlinePresetID)
        }
    }

    /// Drops the edits not yet saved: the previews go back to what the widgets show.
    func revertLook() {
        presetID = presets.selected
        look = savedLook
        roundPresetID = roundPresets.selected
        roundLook = savedRoundLook
        inlinePresetID = inlinePresets.selected
        inlineLook = savedInlineLook
        roundLine = savedRoundLine
        inlineLine = savedInlineLine
    }

    /// Everything a pending count was typed over: the six saved counts and the presets
    /// in hand. When it changes without a row's doing, what was pending no longer applies.
    var countsKey: [String] {
        [presetID, roundPresetID, inlinePresetID] + AppModel.countRows.map { "\(count($0) ?? 0)" }
    }

    /// The count rows of the Widget tab, by id.
    static let countRows = WidgetShape.allCases.flatMap(WidgetWords.countRows)

    /// The count a row of the Widget tab sets, as it is being edited.
    func count(_ row: String) -> Int? {
        switch row {
        case "maxTimesStepper": return look.style.maxTimes
        case "linesStepper": return look.style.linesSet
        case "roundMaxTrains": return roundLook.trains
        case "roundLines": return roundLook.linesSet
        case "inlineMaxTrains": return inlineLook.maxTrains
        case "inlineLines": return inlineLook.lines
        default: return nil
        }
    }

    /// Sets the count of one of the Widget tab's rows. An id that is not one changes nothing.
    func setCount(_ row: String, to value: Int) {
        switch row {
        case "maxTimesStepper": look.style.maxTimes = value
        case "linesStepper": look.style.lines = value
        case "roundMaxTrains": roundLook.trains = value
        case "roundLines": roundLook.lines = value
        case "inlineMaxTrains": inlineLook.maxTrains = value
        case "inlineLines": inlineLook.lines = value
        default: break
        }
    }

    /// Save on the Widget tab: the numbers pending in its count rows, by row id, join
    /// the look being edited, and all of it goes to the widgets.
    func saveLook(counts: [String: Int]) {
        for (row, value) in counts { setCount(row, to: value) }
        saveLook()
    }

    /// Sends the edited looks to the widgets, and keeps each with its preset.
    func saveLook() {
        presets.save(look, for: presetID, builtIn: AppModel.builtInLook(presetID))
        roundPresets.save(roundLook, for: roundPresetID, builtIn: AppModel.builtInRoundLook(roundPresetID))
        inlinePresets.save(inlineLook, for: inlinePresetID, builtIn: AppModel.builtInInlineLook(inlinePresetID))
        savedLook = look
        savedRoundLook = roundLook
        savedInlineLook = inlineLook
        SharedStore.widgetLook = look
        SharedStore.roundLook = roundLook
        SharedStore.inlineLook = inlineLook
        savedRoundLine = roundLine
        savedInlineLine = inlineLine
        SharedStore.roundLine = roundLine
        SharedStore.inlineLine = inlineLine
        reloadWidgets()
    }

    /// Reads every shape's presets, taking over what an older build left: its look that
    /// matches no preset, and its one custom look, become edits on the first preset, and
    /// a preset removed because Default draws the same hands over to Default.
    private static func loadPresets() -> (rectangle: PresetBook<WidgetLook>, round: PresetBook<RoundLook>, inline: PresetBook<InlineLook>) {
        let defaults = UserDefaults.standard
        let rectangle = PresetBook.resolve(
            saved: SharedStore.widgetLook, storedID: defaults.string(forKey: "widgetPresetID"), storedEdits: storedEdits("widgetPresetEdits"),
            custom: oldCustom("customWidgetPreset"), builtIn: WidgetPreset.builtIn.map { (id: $0.id, look: $0.look) }, fallback: WidgetPreset.builtIn[0].id)
        // Presets removed because Default draws the same: whoever is on one moves to
        // Default with its edits, before anything else is worked out.
        let storedRound = PresetBook<RoundLook>.retiring(RoundPreset.retired, storedID: defaults.string(forKey: "roundPresetID"),
                                                          storedEdits: storedEdits("roundPresetEdits"))
        let storedInline = PresetBook<InlineLook>.retiring(InlinePreset.retired, storedID: defaults.string(forKey: "inlinePresetID"),
                                                            storedEdits: storedEdits("inlinePresetEdits"))
        let round = PresetBook.resolve(
            saved: SharedStore.roundLook, storedID: storedRound.id, storedEdits: storedRound.edits,
            custom: oldCustom("customRoundPreset"), builtIn: RoundPreset.builtIn.map { (id: $0.id, look: $0.look) }, fallback: RoundPreset.builtIn[0].id)
        defaults.removeObject(forKey: "customWidgetPreset")
        defaults.removeObject(forKey: "customRoundPreset")
        store(rectangle, id: "widgetPresetID", edits: "widgetPresetEdits")
        store(round, id: "roundPresetID", edits: "roundPresetEdits")
        let inline = PresetBook.resolve(
            saved: SharedStore.inlineLook, storedID: storedInline.id, storedEdits: storedInline.edits,
            custom: nil, builtIn: InlinePreset.builtIn.map { (id: $0.id, look: $0.look) }, fallback: InlinePreset.builtIn[0].id)
        store(inline, id: "inlinePresetID", edits: "inlinePresetEdits")
        // A removed preset left the widget on its look: send the preset it fell back to.
        let rectangleLook = rectangle.look(rectangle.selected, builtIn: builtInLook(rectangle.selected))
        let roundLook = round.look(round.selected, builtIn: builtInRoundLook(round.selected))
        let inlineLook = inline.look(inline.selected, builtIn: builtInInlineLook(inline.selected))
        if rectangleLook != SharedStore.widgetLook || roundLook != SharedStore.roundLook || inlineLook != SharedStore.inlineLook {
            SharedStore.widgetLook = rectangleLook
            SharedStore.roundLook = roundLook
            SharedStore.inlineLook = inlineLook
            WidgetCenter.shared.reloadAllTimelines()
        }
        return (rectangle, round, inline)
    }

    // MARK: Train list preferences

    /// Favorite stops whose column is hidden for now, without unfavoriting them.
    @Published var hiddenColumns: Set<Station> {
        didSet { UserDefaults.standard.set(hiddenColumns.map(\.rawValue), forKey: "hiddenColumns") }
    }

    /// Show AM and PM after times in the train list.
    /// How the Trains tab draws its lists, chosen from the menu at the tab's top right.
    @Published var trainsLook: TrainsLook {
        didSet { UserDefaults.standard.set(trainsLook.rawValue, forKey: TrainsLook.key) }
    }

    @Published var showsPeriod: Bool {
        didSet { UserDefaults.standard.set(showsPeriod, forKey: "showsPeriod") }
    }

    /// The favorite stops that currently get a column.
    var columnStops: [Station] {
        favoriteStops.filter { !hiddenColumns.contains($0) }
    }

    /// Writes a time the way the train list is set to: "7:05 PM" or "7:05".
    func clock(_ date: Date) -> String {
        showsPeriod ? CompactTimes.clockWithPeriod(date) : CompactTimes.clock(date)
    }

    /// Banners put away with their X, by id. They stay away for the rest of that day,
    /// unless PATH posts something new about the issue (`BannerRules`).
    @Published private(set) var dismissedBanners: [String: BannerDismissal] {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(dismissedBanners), forKey: "bannerDismissals") }
    }

    /// The Issues tab lists each line's issues plainly instead of drawing them on its stops.
    @Published var issuesAsList: Bool {
        didSet { UserDefaults.standard.set(issuesAsList, forKey: "issuesAsList") }
    }

    /// Made-up issues for screenshots and UI tests ("-sampleBanners YES"). Never saved.
    private(set) var sampleIssues: [Issue] = []
    /// One more made-up issue that names no line or station, for the Issues tab only.
    private(set) var sampleUnplaced: [Issue] = []

    /// A made-up ended issue, so the archive has something in it for UI tests.
    private(set) var sampleArchived: [Issue] = []

    /// Ended issues, most recently ended first, with the made-up one when asked for.
    var archivedIssues: [Issue] { issues.archived + sampleArchived }

    /// Open issues as the Issues tab lays them out, with the made-up ones when asked for.
    var boardIssues: [Issue] { issues.active + sampleIssues + sampleUnplaced }

    /// Sections that start folded on a fresh install.
    nonisolated static let defaultFoldedSections: Set<String> = ["settings-lines"]

    /// Sections the user has folded away, by name. Remembered between launches.
    @Published var foldedSections: Set<String> {
        didSet { UserDefaults.standard.set(Array(foldedSections), forKey: "foldedSections") }
    }

    /// Stops that get an arrival-time column in the Trains tab.
    @Published var favoriteStops: [Station] {
        didSet { SharedStore.favoriteStops = favoriteStops }
    }

    /// Destinations turned off on the widget and in the destination tabs.
    @Published var hiddenTargets: Set<Station> {
        didSet { SharedStore.hiddenTargets = hiddenTargets; reloadWidgets() }
    }

    /// The lines in the order the user prefers. It orders the destination tabs, the
    /// widget's rows and the round widget's first line.
    @Published var lineOrder: [Station] {
        didSet {
            guard lineOrder != oldValue else { return }
            SharedStore.lineOrder = lineOrder
            reloadWidgets()
        }
    }

    /// The keys of the app's own that hold which preset is chosen and how it was edited.
    nonisolated static let presetKeys = ["widgetPresetID", "widgetPresetEdits", "roundPresetID", "roundPresetEdits", "inlinePresetID", "inlinePresetEdits"]

    init() {
        // "-resetWidgetLooks YES": a UI test starts from the built-in looks, whatever an
        // earlier run that failed left saved.
        if UserDefaults.standard.bool(forKey: "resetWidgetLooks") {
            SharedStore.Kept.presets.keys.forEach(SharedStore.defaults.removeObject(forKey:))
            AppModel.presetKeys.forEach(UserDefaults.standard.removeObject(forKey:))
        }
        let storedSchedule = SharedStore.loadSchedule()
        schedule = storedSchedule
        startsWithLoadingScreen = FirstLoad.shows(usable: FirstLoad.isUsable(storedSchedule, now: Date()),
                                                  firstTryFinished: false,
                                                  forced: FirstLoad.isForced(UserDefaults.standard))
        issues = IssueLog.load()
        manualStation = SharedStore.manualStation
        mutedKinds = SharedStore.mutedKinds
        // The older absolute step ("textSizeStep") is dropped: the app now follows the phone.
        let offset = UserDefaults.standard.object(forKey: "textSizeOffset") as? Int ?? 0
        textSizeOffset = min(max(offset, AppModel.textSizeOffsets.lowerBound), AppModel.textSizeOffsets.upperBound)
        let books = AppModel.loadPresets()
        look = SharedStore.widgetLook
        savedLook = SharedStore.widgetLook
        roundLook = SharedStore.roundLook
        savedRoundLook = SharedStore.roundLook
        presets = books.rectangle
        presetID = books.rectangle.selected
        roundPresets = books.round
        roundPresetID = books.round.selected
        inlineLook = SharedStore.inlineLook
        savedInlineLook = SharedStore.inlineLook
        inlinePresets = books.inline
        inlinePresetID = books.inline.selected
        inlineLine = SharedStore.inlineLine
        savedInlineLine = SharedStore.inlineLine
        legendHidden = UserDefaults.standard.bool(forKey: "widgetLegendHidden")
        // "-sampleWidgetData YES": tests and screenshots draw the same trains every time.
        showsLiveData = AppModel.showsLiveData(stored: UserDefaults.standard.object(forKey: "widgetPreviewLive") as? Bool,
                                               sampleArgument: UserDefaults.standard.bool(forKey: "sampleWidgetData"))
        roundLine = SharedStore.roundLine
        savedRoundLine = SharedStore.roundLine
        hiddenColumns = Set((UserDefaults.standard.stringArray(forKey: "hiddenColumns") ?? []).compactMap(Station.init(rawValue:)))
        showsPeriod = UserDefaults.standard.object(forKey: "showsPeriod") as? Bool ?? true
        trainsLook = TrainsLook.stored(UserDefaults.standard.string(forKey: TrainsLook.key))
        var folded = UserDefaults.standard.stringArray(forKey: "foldedSections").map(Set.init) ?? AppModel.defaultFoldedSections
        // Sections added since start folded once, for people who already have a saved set.
        if !UserDefaults.standard.bool(forKey: "foldedNewSectionsOnce") {
            folded.formUnion(AppModel.defaultFoldedSections)
            UserDefaults.standard.set(true, forKey: "foldedNewSectionsOnce")
        }
        foldedSections = folded
        let today = PathTime.ymd(of: Date())
        let stored = UserDefaults.standard.data(forKey: "bannerDismissals").flatMap { try? JSONDecoder().decode([String: BannerDismissal].self, from: $0) }
        dismissedBanners = (stored ?? [:]).filter { $0.value.day == today }
        issuesAsList = UserDefaults.standard.bool(forKey: "issuesAsList")
        if UserDefaults.standard.bool(forKey: "sampleBanners") {
            sampleIssues = Issue.samples(now: Date())
            sampleUnplaced = [Issue.unplacedSample(now: Date())]
            sampleArchived = [Issue.archivedSample(now: Date())]
        }
        favoriteStops = SharedStore.favoriteStops
        hiddenTargets = SharedStore.hiddenTargets
        lineOrder = SharedStore.lineOrder
        // "-startTab issues" on the command line opens on that tab, for screenshots and UI tests.
        switch UserDefaults.standard.string(forKey: "startTab") {
        case "issues": tab = .issues
        case "settings", "widget": tab = .widget
        default: break
        }
        if Guide.showsWelcomeAtLaunch() { showWelcome() }
        // "-showLoadingScreen 3": the wait ends after 3 seconds, to see the train leave.
        if let seconds = FirstLoad.forcedSeconds(UserDefaults.standard) {
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(seconds))
                self?.firstLoadEndedAt = Date()
            }
        } else if startsWithLoadingScreen, storedSchedule != nil {
            // An old schedule waits for the download only so long, then shows.
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(FirstLoad.longestWaitWithOldSchedule))
                self?.endFirstLoad()
            }
        }
    }

    /// Selecting the tab already showing resets it.
    func select(_ newTab: AppTab) {
        // The shared sheet belongs to the tab it was opened on: it closes with a
        // second tap on that tab, as the tab's own sheets do, and when another tab comes.
        popup = nil
        if newTab == tab {
            resetCount[newTab, default: 0] += 1
            if newTab == .trains {
                visitingStation = nil
                jump(to: Date())
            }
        } else {
            tab = newTab
        }
    }

    /// The station everything starts from: one the widget sent us to, else the one the
    /// user chose, else the nearest, else Journal Square.
    func station(nearest: Station?) -> Station {
        visitingStation ?? manualStation ?? nearest ?? .journalSquare
    }

    /// Chooses the "from" station and remembers it. `nil` follows the nearest station.
    func chooseStation(_ station: Station?) {
        visitingStation = nil
        manualStation = station
    }

    /// Shows today's trains from `origin` towards `target`, as when a widget line is tapped.
    func open(origin: Station, target: Station) {
        visitingStation = origin == (manualStation ?? LocationService.shared.station ?? .journalSquare) ? nil : origin
        browseTarget = target
        tab = .trains
        jump(to: Date())
    }

    /// Opens the station list on the Trains tab, where each stop has its star.
    func editFavorites() {
        tab = .trains
        favoritesRequests += 1
    }

    /// Open issues that count towards the Issues badge: the ones whose kind is not muted.
    var badgeIssues: [Issue] {
        issues.active.filter { !mutedKinds.contains($0.kind) }
    }

    // MARK: Banners

    /// Open, unmuted issues that name `station` or a line from it to `target`, with why.
    /// The station's own come first. Issues the text does not place stay on the Issues tab.
    func relevantIssues(station: Station, target: Station?) -> [(issue: Issue, relevance: IssueRelevance)] {
        let matched = badgeIssues.compactMap { issue in
            IssueMatcher.relevance(of: issue, station: station, target: target).map { (issue: issue, relevance: $0) }
        }
        let samples = sampleIssues.map { (issue: $0, relevance: IssueRelevance.line) }
        return (matched + samples).sorted { $0.relevance == .station && $1.relevance != .station }
    }

    /// Whether a banner closed today is still away. `issue` is the issue it stands for,
    /// if any: news about it brings the banner back.
    func isBannerDismissed(_ id: String, issue: Issue? = nil, now: Date) -> Bool {
        BannerRules.isHidden(dismissedBanners[id], issue: issue, today: PathTime.ymd(of: now))
    }

    /// Puts a banner away until tomorrow, or until PATH says something new about it.
    func dismissBanner(_ id: String, now: Date) {
        let today = PathTime.ymd(of: now)
        let issue = (issues.active + sampleIssues).first { $0.id == id }
        dismissedBanners = dismissedBanners.filter { $0.value.day == today }
            .merging([id: BannerDismissal(day: today, update: issue?.updates.last?.id)]) { _, new in new }
    }

    func setMuted(_ kind: IssueKind, _ muted: Bool) {
        if muted { mutedKinds.insert(kind) } else { mutedKinds.remove(kind) }
    }

    // MARK: Guides

    /// Explains what an action will do and waits for a yes. If the user has ticked
    /// "Don't show this again" for it before, the action just runs.
    func ask(_ guide: Guide) {
        if guide.canBeSilenced, Guide.isSilenced(guide.id) {
            guide.action()
        } else {
            self.guide = guide
        }
    }

    /// Whether the previews start on live data: off until it is turned on, and always
    /// off when a test or screenshot asks for the sample.
    nonisolated static func showsLiveData(stored: Bool?, sampleArgument: Bool) -> Bool {
        sampleArgument ? false : (stored ?? false)
    }

    /// Brings the legend on the Widget tab back, and the tab to its top so it is in view.
    func showLegend() {
        legendHidden = false
        tab = .widget
        resetCount[.widget, default: 0] += 1
    }

    /// Shows the welcome note again, whether or not it has been silenced.
    func showWelcome() {
        guide = .welcome { [weak self] in self?.offerLocation() }
    }

    /// The step after the welcome note: says what location is for and asks for it, unless
    /// that has been settled already. Waits for the welcome note to leave the screen.
    func offerLocation(service: LocationService = .shared) {
        guard Guide.offersLocation(undetermined: service.authorization == .notDetermined) else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            self?.guide = .location { service.requestPermission() }
        }
    }

    /// Puts every preference back the way a fresh install has it, except what is in
    /// `kept`. The timetable, the issue log and what the app has learned about holidays
    /// are never touched.
    func restoreDefaults(keeping kept: Set<SharedStore.Kept> = []) {
        SharedStore.restoreDefaults(keeping: kept)
        Guide.showAllAgain()
        var keys = ["textSizeStep", "textSizeOffset", "showsPeriod", "foldedSections", "dismissedBanners", "bannerDismissals", "issuesAsList", "askedForAlways", "widgetLegendHidden", "locationOfferDeclined", TrainsLook.key]
        if !kept.contains(.presets) { keys += AppModel.presetKeys }
        if !kept.contains(.favoriteStops) { keys.append("hiddenColumns") }
        for key in keys {
            UserDefaults.standard.removeObject(forKey: key)
        }
        manualStation = SharedStore.manualStation
        mutedKinds = SharedStore.mutedKinds
        look = SharedStore.widgetLook
        savedLook = SharedStore.widgetLook
        roundLook = SharedStore.roundLook
        savedRoundLook = SharedStore.roundLook
        roundLine = SharedStore.roundLine
        savedRoundLine = SharedStore.roundLine
        inlineLook = SharedStore.inlineLook
        savedInlineLook = SharedStore.inlineLook
        inlineLine = SharedStore.inlineLine
        savedInlineLine = SharedStore.inlineLine
        if !kept.contains(.presets) {
            presets = PresetBook(selected: WidgetPreset.builtIn[0].id)
            roundPresets = PresetBook(selected: RoundPreset.builtIn[0].id)
            inlinePresets = PresetBook(selected: InlinePreset.builtIn[0].id)
        }
        presetID = presets.selected
        roundPresetID = roundPresets.selected
        inlinePresetID = inlinePresets.selected
        legendHidden = false
        showsLiveData = false
        if !kept.contains(.favoriteStops) { hiddenColumns = [] }
        showsPeriod = true
        trainsLook = .standard
        foldedSections = AppModel.defaultFoldedSections
        dismissedBanners = [:]
        issuesAsList = false
        favoriteStops = SharedStore.favoriteStops
        hiddenTargets = SharedStore.hiddenTargets
        lineOrder = SharedStore.lineOrder
        textSizeOffset = 0
        visitingStation = nil
        reloadWidgets()
    }

    /// Whether hiding one more column would leave the train list with fewer than two:
    /// the user's own station and at least one arrival column always show.
    nonisolated static func canHideColumn(visible: Int) -> Bool {
        visible > 1
    }

    /// Moves every train list to `date`.
    func jump(to date: Date) {
        listAnchor = date
        jumpCount += 1
    }

    func toggleFavorite(_ station: Station) {
        if let index = favoriteStops.firstIndex(of: station) {
            favoriteStops.remove(at: index)
            hiddenColumns.remove(station)
        } else {
            favoriteStops.append(station)
        }
    }

    /// Asks first, then drops every favorite stop and its column.
    func clearFavorites() {
        ask(Guide(
            id: "clear-favorites",
            title: "Clear all favorite stops?",
            points: [
                "The train list goes back to two columns: your station and the destination.",
                "You can pick favorites again at any time, with the star beside a station.",
            ],
            confirm: "Clear",
            isDestructive: true
        ) {
            self.favoriteStops = []
            self.hiddenColumns = []
        })
    }

    func setTarget(_ station: Station, shown: Bool) {
        if shown { hiddenTargets.remove(station) } else { hiddenTargets.insert(station) }
    }

    /// Called whenever the app comes to the foreground.
    func becameActive() {
        LocationService.shared.refresh()
        Task {
            // The widget may have learned today's schedule or logged issues since last
            // time. Reading and decoding the files is kept off the main thread.
            let stored = await Task.detached(priority: .userInitiated) { (SharedStore.loadSchedule(), IssueLog.load()) }.value
            schedule = stored.0
            issues = stored.1
            if AppModel.needsDownload(schedule, now: Date()) {
                await downloadSchedule()
            }
        }
        Task { await refreshIssues() }
        AppModel.scheduleBackgroundRefresh()
    }

    /// PATH changes schedules without notice, and the page is a small download: once a
    /// day. A file from an older build has no ride times, so it is replaced too. A file
    /// dated in the future (the clock was wrong when it was saved) counts as old.
    nonisolated static func needsDownload(_ schedule: ScheduleData?, now: Date, after age: TimeInterval = 24 * 60 * 60) -> Bool {
        guard let schedule else { return true }
        return abs(now.timeIntervalSince(schedule.importedAt)) > age || schedule.travel == nil
    }

    /// What the Trains tab says when the schedule on the phone may be out of date: the
    /// last download failed, or there has been none for days. `nil` when all is well.
    func scheduleWarning(now: Date) -> String? {
        guard let schedule else { return nil }
        let age = abs(now.timeIntervalSince(schedule.importedAt))
        if age > AppModel.oldSchedule {
            return "Last checked \(AppModel.dayText(schedule.importedAt)). PATH may have changed it since."
        }
        if errorMessage != nil {
            return "The latest check failed. Showing the schedule from \(AppModel.dayText(schedule.importedAt))."
        }
        return nil
    }

    nonisolated static let oldSchedule: TimeInterval = 3 * 24 * 60 * 60

    /// "Nov 26", in New York time.
    nonisolated static func dayText(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(timeZone: PathTime.calendar.timeZone).month(.abbreviated).day())
    }

    /// "Nov 26, 2026 at 9:04 PM", in New York time whatever zone the phone is in.
    nonisolated static func stampText(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened, timeZone: PathTime.calendar.timeZone))
    }

    /// Reads the schedule from PATH's website. On failure the schedule already on the
    /// phone stays in use.
    func downloadSchedule() async {
        guard !isImporting else { return }
        isImporting = true
        defer {
            isImporting = false
            endFirstLoad()
        }
        do {
            let fresh = try await WebTimetableImporter.download()
            // Saving, filing and reading back are file work: off the main thread.
            schedule = try await Task.detached(priority: .userInitiated) {
                try SharedStore.save(fresh)
                TimetableArchive.record(fresh)
                return SharedStore.loadSchedule()
            }.value
            errorMessage = nil
            reloadWidgets()
        } catch {
            Log.schedule.error("Schedule download failed: \(error.localizedDescription, privacy: .public)")
            errorMessage = error.localizedDescription
        }
    }

    func refreshIssues() async {
        guard let alerts = await PathAlertFeed.fetch() else { return }
        let before = issues.active.map(\.id)
        let log = await Task.detached(priority: .userInitiated) {
            IssueLog.update { $0.merge(alerts: alerts, now: Date()) }
        }.value
        issues = log
        if log.active.map(\.id) != before {
            reloadWidgets()
        }
    }

    private func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: Background refresh

    /// Asks iOS to wake the app later for a timetable check. iOS picks the actual time.
    nonisolated static func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: refreshTaskID)
        request.earliestBeginDate = Date().addingTimeInterval(12 * 60 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    /// Runs when iOS wakes the app in the background.
    nonisolated static func backgroundRefresh() async {
        scheduleBackgroundRefresh()
        // iOS gives about half a minute. Issues first: they are small and change by the
        // hour. The schedule page only when the one on the phone is getting old, and
        // neither is allowed to wait long on a slow answer.
        if let alerts = await PathAlertFeed.fetch(timeout: 12) {
            IssueLog.update { $0.merge(alerts: alerts, now: Date()) }
        }
        if needsDownload(SharedStore.loadSchedule(), now: Date(), after: 20 * 60 * 60) {
            if let fresh = try? await WebTimetableImporter.download(timeout: 15), (try? SharedStore.save(fresh)) != nil {
                TimetableArchive.record(fresh)
            }
        }
        WidgetCenter.shared.reloadAllTimelines()
    }
}
