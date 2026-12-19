import SwiftUI
import os
import Combine
import WidgetKit
import BackgroundTasks

enum AppTab: String, Hashable {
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

    @Published private(set) var schedule: ScheduleData? {
        didSet { if FirstLoad.isUsable(schedule, now: AppClock.now()) { endFirstLoad() } }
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
        guard startsWithLoadingScreen, firstLoadEndedAt == nil, !FirstLoad.isForced(
            UserDefaults.standard
        ) else { return }
        firstLoadEndedAt = Date()
    }
    @Published var errorMessage: String?

    // MARK: Navigation

    @Published private(set) var tab: AppTab = .trains
    /// Where the rider last looked on each screen, kept between launches (`RememberedChoices`).
    /// Not published: a screen reads it as it appears and writes it as it changes.
    private(set) var remembered = RememberedChoices() {
        didSet { if remembered != oldValue { remembered.save(to: .standard) } }
    }
    /// A widget's line was just opened: the destination it asked for stands, whatever
    /// was last looked at from that station.
    private var keepsBrowseTarget = false

    /// Brings a tab forward, and remembers it as the one last showing.
    private func show(_ newTab: AppTab) {
        // The Trains view is left for another tab: a station picked and not saved is
        // let go, and the last saved one shows when Trains is back.
        if tab == .trains, newTab != .trains { stationLeft(.anotherTab) }
        tab = newTab
        remembered.tab = newTab
    }

    /// The shape showing on the Widget tab.
    func remember(shape: WidgetShape) { remembered.widgetShape = shape }
    /// The line showing on the Issues tab.
    func remember(issueTab: IssueTab) { remembered.issueTab = issueTab }
    /// "Muted issues" in Settings was opened or closed.
    func remember(showsMutedIssues: Bool) { remembered.showsMutedIssues = showsMutedIssues }

    /// The rider turned to `target`'s trains at `origin`: shown, and remembered for that station.
    func browse(_ target: Station?, from origin: Station) {
        browseTarget = target
        remembered.setTarget(target, from: origin)
    }

    /// The Trains tab is at `origin`, at launch or because the station changed: the
    /// destination last looked at from there comes back, unless a widget's line has just
    /// been opened.
    func restoreTarget(from origin: Station) {
        if keepsBrowseTarget {
            keepsBrowseTarget = false
        } else if let target = remembered.target(from: origin) {
            browseTarget = target
        }
    }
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
    /// The Trains list on screen stands far enough from the next train for "Now" to be
    /// offered (`BackToTop`), as that list says. The tab bar's trailing accessory reads it.
    @Published var nowIsOffered = false
    /// Goes up when "Now" beside the tab bar is tapped: the Trains tab takes its list back
    /// to the next train.
    @Published private(set) var nowRequests = 0

    // MARK: Preferences

    @Published var manualStation: Station? {
        didSet { SharedStore.manualStation = manualStation; reloadWidgets() }
    }

    /// A station picked by hand with location on, and not saved yet (`StationPick`): the
    /// app shows it, the stored station and the widgets wait for Save. Never stored.
    @Published private(set) var stationDraft: StationDraft?
    /// What softens the content under every header: Apple's scroll edge effect or the
    /// custom fade ("Header blur" in Settings; `HeaderEffect`). Stored; the default is
    /// the theme's (`Theme.Header.effect`).
    @Published var headerEffect: HeaderEffect {
        didSet { UserDefaults.standard.set(
            headerEffect.rawValue,
            forKey: AppModel.headerEffectKey
        ) }
    }
    nonisolated static let headerEffectKey = "headerEffect"
    /// How softly the custom fade softens, as a share of Apple's soft edge at every height
    /// ("Header" in Settings, its slider; `HeaderBlur` has the range, the stops and the
    /// default, the theme's 75%). Stored under its own key (`headerShareOfApple`, from
    /// 2026-12-15); nothing stored is the theme's softness.
    @Published var headerSoftness: Double {
        didSet { UserDefaults.standard.set(headerSoftness, forKey: HeaderBlur.storedKey) }
    }
    /// Forgets a softness an earlier Header blur slider kept (on the scales of one blur at
    /// every height, until 2026-12-15): it is never read, and the slider of a share of
    /// Apple's starts at the theme's softness.
    static func forgetHeaderBlur(_ defaults: UserDefaults = .standard) {
        for key in HeaderBlur.forgottenKeys { defaults.removeObject(forKey: key) }
    }

    /// The softness stored by the slider, brought onto a stop; the theme's when none.
    static func loadHeaderSoftness(_ defaults: UserDefaults = .standard) -> Double {
        HeaderBlur.clamped(defaults.object(forKey: HeaderBlur.storedKey) as? Double)
    }

    /// The station picked by hand as the app shows it; `nil` follows the nearest.
    var shownManualStation: Station? { StationPick.shown(
        saved: manualStation,
        draft: stationDraft
    ) }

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

    /// Each shape's presets as the Widget tab works on them (`PresetDesk`): what the
    /// widget has saved, the preset being viewed, and the unsaved changes each preset
    /// holds. Only `saveLook(_:)` changes what is saved and what the widgets draw.
    @Published private(set) var rectangleDesk: PresetDesk<WidgetLook> {
        didSet { if rectangleDesk.book != oldValue.book { AppModel.store(
            rectangleDesk.book,
            id: "widgetPresetID",
            edits: "widgetPresetEdits"
        ) } }
    }
    @Published private(set) var roundDesk: PresetDesk<RoundLook> {
        didSet { if roundDesk.book != oldValue.book { AppModel.store(
            roundDesk.book,
            id: "roundPresetID",
            edits: "roundPresetEdits"
        ) } }
    }
    @Published private(set) var inlineDesk: PresetDesk<InlineLook> {
        didSet { if inlineDesk.book != oldValue.book { AppModel.store(
            inlineDesk.book,
            id: "inlinePresetID",
            edits: "inlinePresetEdits"
        ) } }
    }

    /// The Rectangle preset being viewed, as it is being edited: saved plus its draft.
    var look: WidgetLook {
        get { rectangleDesk.look(rectangleDesk.viewed) ?? WidgetLook() }
        set { rectangleDesk.edit(newValue) }
    }
    /// What the Rectangle widget is drawing with.
    var savedLook: WidgetLook { rectangleDesk.savedLook(rectangleDesk.inUse) ?? WidgetLook() }
    /// The Rectangle preset showing in the carousel; the widget is on `presets.selected`.
    var presetID: String { rectangleDesk.viewed }
    /// The Rectangle preset the widget is on, and the edits saved to each preset.
    var presets: PresetBook<WidgetLook> { rectangleDesk.book }

    var fontStyle: WidgetFontStyle {
        get { look.font }
        set { look.font = newValue }
    }

    var widgetStyle: WidgetStyle {
        get { look.style }
        set { look.style = newValue }
    }

    /// The same for the round widget. Each shape has its own presets, edits and drafts.
    var roundLook: RoundLook {
        get { roundDesk.look(roundDesk.viewed) ?? RoundLook() }
        set { roundDesk.edit(newValue) }
    }
    var savedRoundLook: RoundLook { roundDesk.savedLook(roundDesk.inUse) ?? RoundLook() }
    var roundPresetID: String { roundDesk.viewed }
    var roundPresets: PresetBook<RoundLook> { roundDesk.book }

    /// The line the round widget follows, as it is being edited on the viewed preset.
    /// `nil` is the first line shown. Like the look, it reaches the widget on Save.
    var roundLine: Station? {
        get { roundDesk.line(roundDesk.viewed) }
        set { roundDesk.choose(line: newValue) }
    }
    var savedRoundLine: Station? { roundDesk.savedLine }

    /// And for the inline widget.
    var inlineLook: InlineLook {
        get { inlineDesk.look(inlineDesk.viewed) ?? InlineLook() }
        set { inlineDesk.edit(newValue) }
    }
    var savedInlineLook: InlineLook { inlineDesk.savedLook(inlineDesk.inUse) ?? InlineLook() }
    var inlinePresetID: String { inlineDesk.viewed }
    var inlinePresets: PresetBook<InlineLook> { inlineDesk.book }

    var inlineLine: Station? {
        get { inlineDesk.line(inlineDesk.viewed) }
        set { inlineDesk.choose(line: newValue) }
    }
    var savedInlineLine: Station? { inlineDesk.savedLine }

    /// Cancel and Save are offered on `shape`'s page: the preset viewed there holds
    /// unsaved changes, or is not the one its widget is on.
    func showsSaveButtons(_ shape: WidgetShape) -> Bool {
        switch shape {
        case .rectangle: return rectangleDesk.showsButtons
        case .round: return roundDesk.showsButtons
        case .inline: return inlineDesk.showsButtons
        }
    }

    /// Something on some shape is not saved: a draft on any preset, or a preset viewed
    /// that its widget is not on.
    var hasUnsavedLook: Bool {
        rectangleDesk.hasAnythingUnsaved || roundDesk.hasAnythingUnsaved || inlineDesk.hasAnythingUnsaved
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
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(
            [String: Look].self,
            from: $0
        ) } ?? [:]
    }

    /// The custom look an older build kept under `key`, wrapped with the date it was saved.
    private static func oldCustom<Look: Codable>(_ key: String) -> Look? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(
            OldCustomPreset<Look>.self,
            from: $0
        ) }?.look
    }

    private static func builtInLook(_ id: String) -> WidgetLook {
        WidgetPreset.builtIn.first { $0.id == id }?.look ?? WidgetLook()
    }

    private static func builtInRoundLook(_ id: String) -> RoundLook {
        RoundPreset.builtIn.first { $0.id == id }?.look ?? RoundLook()
    }

    private static func builtInInlineLook(_ id: String) -> InlineLook {
        InlinePreset.builtIn.first { $0.id == id }?.look ?? InlineLook()
    }

    /// What a rectangle preset's card draws: what is saved to it, with its draft.
    func look(forPreset id: String) -> WidgetLook {
        rectangleDesk.look(id) ?? WidgetLook()
    }

    func roundLook(forPreset id: String) -> RoundLook {
        roundDesk.look(id) ?? RoundLook()
    }

    func inlineLook(forPreset id: String) -> InlineLook {
        inlineDesk.look(id) ?? InlineLook()
    }

    /// Whether a preset, as its card draws it, differs from the way it is built.
    func isEdited(preset id: String, shape: WidgetShape) -> Bool {
        switch shape {
        case .rectangle: return rectangleDesk.differsFromBuiltIn(id)
        case .round: return roundDesk.differsFromBuiltIn(id)
        case .inline: return inlineDesk.differsFromBuiltIn(id)
        }
    }

    /// Whether a preset that is not being viewed holds changes that were not saved.
    func isUnsaved(preset id: String, shape: WidgetShape) -> Bool {
        switch shape {
        case .rectangle: return rectangleDesk.isUnsaved(id)
        case .round: return roundDesk.isUnsaved(id)
        case .inline: return inlineDesk.isUnsaved(id)
        }
    }

    /// Turns the carousel to another preset. The one left behind keeps what was not
    /// saved on it, and its card says so; the widget stays on its preset until Save.
    func selectPreset(_ id: String, shape: WidgetShape) {
        switch shape {
        case .rectangle: rectangleDesk.view(id)
        case .round: roundDesk.view(id)
        case .inline: inlineDesk.view(id)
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
        case .rectangle: rectangleDesk.restore()
        case .round: roundDesk.restore()
        case .inline: inlineDesk.restore()
        }
    }

    /// Cancel on `shape`'s page: the viewed preset's unsaved changes are dropped and the
    /// strip is back on the preset the widget is on. Other presets keep their drafts.
    func cancelLook(_ shape: WidgetShape) {
        switch shape {
        case .rectangle: rectangleDesk.cancel()
        case .round: roundDesk.cancel()
        case .inline: inlineDesk.cancel()
        }
    }

    /// Save on `shape`'s page: the preset viewed there, with its unsaved changes, is the
    /// one that shape's widget is on, and goes to the widget. Nothing else is saved:
    /// other presets keep their drafts, and the other shapes are not touched.
    func saveLook(_ shape: WidgetShape) {
        switch shape {
        case .rectangle:
            rectangleDesk.save()
            SharedStore.widgetLook = savedLook
        case .round:
            roundDesk.save()
            SharedStore.roundLook = savedRoundLook
            SharedStore.roundLine = savedRoundLine
        case .inline:
            inlineDesk.save()
            SharedStore.inlineLook = savedInlineLook
            SharedStore.inlineLine = savedInlineLine
        }
        reloadWidgets()
    }

    /// The desks as a launch finds them: what is stored, and no drafts.
    private static func loadDesks() -> (rectangle: PresetDesk<WidgetLook>, round: PresetDesk<RoundLook>, inline: PresetDesk<InlineLook>) {
        let books = loadPresets()
        return (PresetDesk(
            book: books.rectangle,
            builtIn: WidgetPreset.builtIn.map { (id: $0.id, look: $0.look) }
        ),
                PresetDesk(
                    book: books.round,
                    line: SharedStore.roundLine,
                    builtIn: RoundPreset.builtIn.map { (id: $0.id, look: $0.look) }
                ),
                PresetDesk(
                    book: books.inline,
                    line: SharedStore.inlineLine,
                    builtIn: InlinePreset.builtIn.map { (id: $0.id, look: $0.look) }
                ))
    }

    /// Reads every shape's presets, taking over what an older build left: its look that
    /// matches no preset, and its one custom look, become edits on the first preset, and
    /// a preset removed because Default draws the same hands over to Default.
    private static func loadPresets() -> (rectangle: PresetBook<WidgetLook>, round: PresetBook<RoundLook>, inline: PresetBook<InlineLook>) {
        let defaults = UserDefaults.standard
        let rectangle = PresetBook.resolve(
            saved: SharedStore.widgetLook,
            storedID: defaults.string(forKey: "widgetPresetID"),
            storedEdits: storedEdits("widgetPresetEdits"),
            custom: oldCustom("customWidgetPreset"),
            builtIn: WidgetPreset.builtIn.map { (id: $0.id, look: $0.look) },
            fallback: WidgetPreset.builtIn[0].id
        )
        // Presets removed because Default draws the same: whoever is on one moves to
        // Default with its edits, before anything else is worked out.
        let storedRound = PresetBook<RoundLook>.retiring(
            RoundPreset.retired,
            storedID: defaults.string(forKey: "roundPresetID"),
            storedEdits: storedEdits("roundPresetEdits")
        )
        let storedInline = PresetBook<InlineLook>.retiring(
            InlinePreset.retired,
            storedID: defaults.string(forKey: "inlinePresetID"),
            storedEdits: storedEdits("inlinePresetEdits")
        )
        let round = PresetBook.resolve(
            saved: SharedStore.roundLook,
            storedID: storedRound.id,
            storedEdits: storedRound.edits,
            custom: oldCustom("customRoundPreset"),
            builtIn: RoundPreset.builtIn.map { (id: $0.id, look: $0.look) },
            fallback: RoundPreset.builtIn[0].id
        )
        defaults.removeObject(forKey: "customWidgetPreset")
        defaults.removeObject(forKey: "customRoundPreset")
        store(rectangle, id: "widgetPresetID", edits: "widgetPresetEdits")
        store(round, id: "roundPresetID", edits: "roundPresetEdits")
        let inline = PresetBook.resolve(
            saved: SharedStore.inlineLook,
            storedID: storedInline.id,
            storedEdits: storedInline.edits,
            custom: nil,
            builtIn: InlinePreset.builtIn.map { (id: $0.id, look: $0.look) },
            fallback: InlinePreset.builtIn[0].id
        )
        store(inline, id: "inlinePresetID", edits: "inlinePresetEdits")
        // A removed preset left the widget on its look: send the preset it fell back to.
        let rectangleLook = rectangle.look(
            rectangle.selected,
            builtIn: builtInLook(rectangle.selected)
        )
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
        didSet { UserDefaults.standard.set(
            try? JSONEncoder().encode(dismissedBanners),
            forKey: "bannerDismissals"
        ) }
    }

    /// The Issues tab lists each line's issues plainly instead of drawing them on its stops.
    @Published var issuesAsList: Bool {
        didSet { UserDefaults.standard.set(issuesAsList, forKey: "issuesAsList") }
    }

    /// Made-up issues for screenshots and UI tests ("-sampleBanners YES"). Never saved.
    private(set) var sampleIssues: [Issue] = []
    /// One more made-up issue that names no line or station, for the Issues tab only.
    private(set) var sampleUnplaced: [Issue] = []

    /// A made-up state of PATH for pictures and UI tests ("-stagedScene suspended"),
    /// debug builds only. Its issues are open issues like PATH's own while the app runs.
    private(set) var stagedScene: StagedScene?
    /// Demo mode, as the launch arguments asked for it (`DemoMode`): a fixed clock, the
    /// offline feed, a station, a sheet to open. Debug builds only; always `nil` in a release.
    private(set) var demo: DemoMode?
    private(set) var stagedIssues: [Issue] = []
    /// Goes up when the next train's stops should open ("-stagedScene" pictures): the
    /// list on screen answers it.
    @Published private(set) var stopsRequests = 0

    /// Opens the stops of the next train on the list showing. A debug hook for pictures.
    func showNextStops() { stopsRequests += 1 }

    /// Goes up when the Settings sheet should open over the Widget tab, for pictures.
    @Published private(set) var settingsRequests = 0

    /// Opens Settings over the Widget tab. A debug hook for pictures, as `showNextStops`.
    func showSettings() { settingsRequests += 1 }

    /// Goes up when "Go to date" should open on the Trains tab, for pictures.
    @Published private(set) var dateRequests = 0

    /// Opens the sheet demo mode names (`-demoOpen`), once the screens are drawn.
    func openDemoSheet() async {
        guard let opens = demo?.opens else { return }
        try? await Task.sleep(for: DemoOpen.delay)
        switch opens {
        case .stops: showNextStops()
        case .settings: showSettings()
        case .date: dateRequests += 1
        case .issue, .suspension:
            if let issue = opens.issue(in: openIssues) { present(.issue(issue)) }
        }
    }

    /// The live trains as the screen should have them: PATH's, less whatever a staged
    /// scene takes away.
    func staged(_ arrivals: [RealtimeArrival]) -> [RealtimeArrival] {
        stagedScene?.arrivals(arrivals) ?? arrivals
    }

    /// Every open issue: PATH's, the app's own, and a staged scene's.
    var openIssues: [Issue] { issues.active + stagedIssues }

    /// A made-up ended issue, so the archive has something in it for UI tests.
    private(set) var sampleArchived: [Issue] = []

    /// Ended issues, most recently ended first, with the made-up one when asked for.
    var archivedIssues: [Issue] { issues.archived + sampleArchived }

    /// Open issues as the Issues tab lays them out, with the made-up ones when asked for.
    var boardIssues: [Issue] { openIssues + sampleIssues + sampleUnplaced }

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
        #if DEBUG
        // Demo mode is read before anything asks the time, so every "now" is its clock.
        demo = DemoMode.read { UserDefaults.standard.object(forKey: $0) }
        AppClock.fixed = demo?.clock
        listAnchor = AppClock.now()
        #endif
        var storedSchedule = SharedStore.loadSchedule()
        #if DEBUG
        if demo?.offlineFeed == true { storedSchedule = DemoFeed.schedule(now: AppClock.now()) }
        #endif
        schedule = storedSchedule
        startsWithLoadingScreen = FirstLoad.shows(
            usable: FirstLoad.isUsable(storedSchedule, now: AppClock.now()),
            firstTryFinished: false,
            forced: FirstLoad.isForced(UserDefaults.standard)
        )
        issues = IssueLog.load()
        // Demo mode's station and favorites are set as they are first read, so nothing
        // is stored: they are for this launch only.
        manualStation = demo?.station ?? SharedStore.manualStation
        mutedKinds = SharedStore.mutedKinds
        // The older absolute step ("textSizeStep") is dropped: the app now follows the phone.
        // What the earlier Header blur slider kept (until 2026-12-14) is forgotten; the
        // slider of 2026-12-15 keeps its own.
        AppModel.forgetHeaderBlur()
        headerSoftness = AppModel.loadHeaderSoftness()
        headerEffect = HeaderEffect.stored(
            UserDefaults.standard.string(forKey: AppModel.headerEffectKey),
            standard: Theme.Header.effect
        )
        let offset = UserDefaults.standard.object(forKey: "textSizeOffset") as? Int ?? 0
        textSizeOffset = min(
            max(offset, AppModel.textSizeOffsets.lowerBound),
            AppModel.textSizeOffsets.upperBound
        )
        let desks = AppModel.loadDesks()
        rectangleDesk = desks.rectangle
        roundDesk = desks.round
        inlineDesk = desks.inline
        legendHidden = UserDefaults.standard.bool(forKey: "widgetLegendHidden")
        // "-sampleWidgetData YES": tests and screenshots draw the same trains every time.
        // "-widgetPreviewLive YES" arrives as the word "YES", which `bool(forKey:)` reads
        // and `as? Bool` did not (found 2026-12-18): the argument had no effect.
        let live = UserDefaults.standard.object(forKey: "widgetPreviewLive") == nil
            ? nil
            : UserDefaults.standard.bool(forKey: "widgetPreviewLive")
        showsLiveData = AppModel.showsLiveData(
            stored: live,
            sampleArgument: UserDefaults.standard.bool(forKey: "sampleWidgetData")
        )
        hiddenColumns = Set(
            (UserDefaults.standard.stringArray(
                forKey: "hiddenColumns"
            ) ?? []).compactMap(Station.init(rawValue:))
        )
        showsPeriod = UserDefaults.standard.object(forKey: "showsPeriod") as? Bool ?? true
        trainsLook = TrainsLook.stored(UserDefaults.standard.string(forKey: TrainsLook.key))
        var folded = UserDefaults.standard.stringArray(forKey: "foldedSections").map(Set.init) ?? AppModel.defaultFoldedSections
        // Sections added since start folded once, for people who already have a saved set.
        if !UserDefaults.standard.bool(forKey: "foldedNewSectionsOnce") {
            folded.formUnion(AppModel.defaultFoldedSections)
            UserDefaults.standard.set(true, forKey: "foldedNewSectionsOnce")
        }
        foldedSections = folded
        let today = PathTime.ymd(of: AppClock.now())
        let stored = UserDefaults.standard.data(forKey: "bannerDismissals").flatMap { try? JSONDecoder().decode([String: BannerDismissal].self, from: $0) }
        dismissedBanners = (stored ?? [:]).filter { $0.value.day == today }
        issuesAsList = UserDefaults.standard.bool(forKey: "issuesAsList")
        if UserDefaults.standard.bool(forKey: "sampleBanners") {
            sampleIssues = Issue.samples(now: AppClock.now())
            sampleUnplaced = [Issue.unplacedSample(now: AppClock.now())]
            sampleArchived = [Issue.archivedSample(now: AppClock.now())]
        }
        #if DEBUG
        stagedScene = StagedScene.named(UserDefaults.standard.string(forKey: "stagedScene"))
        stagedIssues = stagedScene?.issues(now: AppClock.now()) ?? []
        if demo?.offlineFeed == true {
            // The sample's issues stand for PATH's, and nothing stored or fetched is shown.
            let now = AppClock.now()
            issues = IssueLog()
            stagedIssues += DemoFeed.issues(now: now)
            sampleArchived += DemoFeed.archived(now: now)
            let schedule = storedSchedule
            // Worked out off the main thread: every station's trains, as PATH's feed has them.
            SharedFeed.standIn = { now in
                await Task.detached(priority: .userInitiated) { DemoFeed.look(
                    schedule: schedule,
                    now: now
                ) }.value
            }
        }
        #endif
        favoriteStops = demo?.favorites ?? SharedStore.favoriteStops
        hiddenTargets = SharedStore.hiddenTargets
        lineOrder = SharedStore.lineOrder
        // The tab last showing, or "-startTab issues" on the command line for screenshots
        // and UI tests; "-forgetChoices YES" opens every screen on its default.
        remembered = RememberedChoices.load(
            from: .standard,
            forgets: UserDefaults.standard.bool(forKey: "forgetChoices")
        )
        tab = RememberedChoices.startTab(
            argument: UserDefaults.standard.string(forKey: "startTab"),
            remembered: remembered.tab
        )
        #if DEBUG
        // The demo's shape is remembered as `-startTab`'s tab is; its line is never stored.
        if let shape = demo?.shape { remembered.widgetShape = shape }
        if let target = demo?.target {
            browseTarget = target
            keepsBrowseTarget = true
        }
        #endif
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
                jump(to: AppClock.now())
            }
        } else {
            show(newTab)
        }
    }

    /// The station everything starts from: one the widget sent us to, else the one the
    /// user chose, else the nearest, else Journal Square.
    func station(nearest: Station?) -> Station {
        visitingStation ?? shownManualStation ?? nearest ?? .journalSquare
    }

    /// Chooses the "from" station and remembers it. `nil` follows the nearest station.
    /// With location on (`hasLocation`) the pick is a draft until `saveStation`; without,
    /// it is stored at once, as it always was.
    func chooseStation(_ station: Station?, hasLocation: Bool = false) {
        visitingStation = nil
        switch StationPick.outcome(
            picking: station,
            saved: manualStation,
            hasLocation: hasLocation
        ) {
        case .save(let station):
            stationDraft = nil
            manualStation = station
        case .draft(let draft):
            stationDraft = draft
        }
    }

    /// Save on the station's footer: the pick is stored and the widgets follow it.
    func saveStation() {
        guard let draft = stationDraft else { return }
        stationDraft = nil
        manualStation = draft.station
    }

    /// Something happened to the Trains view while a pick may be waiting
    /// (`StationPick.Event`): the pick is kept or let go as `StationPick.leaves` says.
    /// Whoever covers the Trains view with a screen of its own reports it here.
    func stationLeft(_ event: StationPick.Event) {
        let kept = StationPick.draft(stationDraft, after: event)
        if kept != stationDraft { stationDraft = kept }
    }

    /// Cancel: back to the stored station, or the nearest when none is stored.
    func cancelStation() {
        stationDraft = nil
    }

    /// Shows today's trains from `origin` towards `target`, as when a widget line is tapped.
    func open(origin: Station, target: Station) {
        visitingStation = origin == (shownManualStation ?? LocationService.shared.station ?? .journalSquare) ? nil : origin
        browseTarget = target
        keepsBrowseTarget = true
        show(.trains)
        jump(to: AppClock.now())
    }

    /// Opens the station list on the Trains tab, where each stop has its star.
    func editFavorites() {
        show(.trains)
        favoritesRequests += 1
    }

    /// "Now" beside the tab bar was tapped: the Trains list goes back to the next train.
    func requestNow() {
        nowRequests += 1
    }

    /// Open issues that count towards the Issues badge: the ones whose kind is not muted.
    var badgeIssues: [Issue] {
        openIssues.filter { !$0.isSilenced(by: mutedKinds) }
    }

    // MARK: Banners

    /// Open, unmuted issues that name `station` or a line from it to `target`, with why.
    /// The station's own come first. Issues the text does not place stay on the Issues tab.
    func relevantIssues(
        station: Station,
        target: Station?
    ) -> [(issue: Issue, relevance: IssueRelevance)] {
        let matched = badgeIssues.compactMap { issue in
            IssueMatcher.relevance(
                of: issue,
                station: station,
                target: target
            ).map { (issue: issue, relevance: $0) }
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
        let issue = (openIssues + sampleIssues).first { $0.id == id }
        dismissedBanners = dismissedBanners.filter { $0.value.day == today }
            .merging(
                [id: BannerDismissal(day: today, update: issue?.updates.last?.id)]
            ) { _, new in new }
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
        show(.widget)
        resetCount[.widget, default: 0] += 1
    }

    /// Shows the welcome note again, whether or not it has been silenced.
    func showWelcome() {
        guide = .welcome { [weak self] in self?.offerLocation() }
    }

    /// The step after the welcome note: says what location is for and asks for it, unless
    /// that has been settled already. Waits for the welcome note to leave the screen.
    func offerLocation(service: LocationService = .shared) {
        guard Guide.offersLocation(
            undetermined: service.authorization == .notDetermined
        ) else { return }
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
        var keys = HeaderBlur.forgottenKeys + [HeaderBlur.storedKey, AppModel.headerEffectKey, "textSizeStep", "textSizeOffset", "showsPeriod", "foldedSections", "dismissedBanners", "bannerDismissals", "issuesAsList", "askedForAlways", "widgetLegendHidden", "locationOfferDeclined", TrainsLook.key, RememberedChoices.key]
        if !kept.contains(.presets) { keys += AppModel.presetKeys }
        if !kept.contains(.favoriteStops) { keys.append("hiddenColumns") }
        for key in keys {
            UserDefaults.standard.removeObject(forKey: key)
        }
        stationDraft = nil
        manualStation = SharedStore.manualStation
        mutedKinds = SharedStore.mutedKinds
        // What the widgets draw and which preset each is on were reset or kept above;
        // the desks are read again as a launch reads them, so every draft is dropped.
        let desks = AppModel.loadDesks()
        rectangleDesk = desks.rectangle
        roundDesk = desks.round
        inlineDesk = desks.inline
        legendHidden = false
        showsLiveData = false
        if !kept.contains(.favoriteStops) { hiddenColumns = [] }
        showsPeriod = true
        trainsLook = .defaultLook
        foldedSections = AppModel.defaultFoldedSections
        dismissedBanners = [:]
        issuesAsList = false
        favoriteStops = SharedStore.favoriteStops
        hiddenTargets = SharedStore.hiddenTargets
        lineOrder = SharedStore.lineOrder
        textSizeOffset = 0
        headerEffect = Theme.Header.effect
        headerSoftness = HeaderBlur.standard
        // Setting it stored it again: the key goes, so the default is not a stored value.
        UserDefaults.standard.removeObject(forKey: HeaderBlur.storedKey)
        UserDefaults.standard.removeObject(forKey: AppModel.headerEffectKey)
        visitingStation = nil
        // Where to look is forgotten too, but the tab showing stays: the next launch opens on Trains.
        remembered = RememberedChoices()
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
        ask(
            Guide(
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
            }
        )
    }

    func setTarget(_ station: Station, shown: Bool) {
        if shown { hiddenTargets.remove(station) } else { hiddenTargets.insert(station) }
    }

    /// Called whenever the app comes to the foreground.
    func becameActive() {
        LocationService.shared.refresh()
        // The widgets measure the room iOS gives them; the screen's width says which phone that was on.
        SharedStore.screenWidth = InlineRoom.screenWidth
        // Demo mode's offline feed: nothing is read from the store or asked of PATH.
        if isOffline { return }
        Task {
            // The widget may have learned today's schedule or logged issues since last
            // time. Reading and decoding the files is kept off the main thread.
            let stored = await Task.detached(priority: .userInitiated) { (SharedStore.loadSchedule(), IssueLog.load()) }.value
            schedule = stored.0
            issues = stored.1
            // Once a phone, a schedule saved before each train's line was recorded is
            // downloaded again at once, so the trains take their lines' colours
            // (`LineDownload`, 2026-12-18).
            let forLines = LineDownload.claim(schedule)
            if forLines || AppModel.needsDownload(schedule, now: AppClock.now()) {
                await downloadSchedule()
            }
        }
        Task { await refreshIssues() }
        AppModel.scheduleBackgroundRefresh()
    }

    /// Demo mode's offline feed is on: the sample stands for PATH, and PATH is never asked.
    var isOffline: Bool { demo?.offlineFeed == true }

    /// PATH changes schedules without notice, and the page is a small download: once a
    /// day. A file from an older build has no ride times, so it is replaced too. A file
    /// dated in the future (the clock was wrong when it was saved) counts as old.
    nonisolated static func needsDownload(
        _ schedule: ScheduleData?,
        now: Date,
        after age: TimeInterval = 24 * 60 * 60
    ) -> Bool {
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
        date.formatted(
            Date.FormatStyle(timeZone: PathTime.calendar.timeZone).month(.abbreviated).day()
        )
    }

    /// "Nov 26, 2026 at 9:04 PM", in New York time whatever zone the phone is in.
    nonisolated static func stampText(_ date: Date) -> String {
        date.formatted(
            Date.FormatStyle(
                date: .abbreviated,
                time: .shortened,
                timeZone: PathTime.calendar.timeZone
            )
        )
    }

    /// Reads the schedule from PATH's website. On failure the schedule already on the
    /// phone stays in use.
    func downloadSchedule() async {
        guard !isImporting, !isOffline else { return }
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
            Log.schedule.error(
                "Schedule download failed: \(error.localizedDescription, privacy: .public)"
            )
            errorMessage = error.localizedDescription
        }
    }

    func refreshIssues() async {
        guard !isOffline else { return }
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
