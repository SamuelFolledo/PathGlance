# Glossary

One meaning per word, in the app, in code and in these docs.

| Word | Meaning | In code |
|---|---|---|
| Station | Where you start from. Nearest follows your location; a chosen one stays. | `Station`, `AppModel.station(nearest:)` |
| Destination, line | Where a train from your station ends up; one destination tab and one widget row each. | `BoardRules`, `target` |
| Favorite stop | A stop on the way that gets its own column in the train list. | `favoriteStops` |
| Column | One stop's times in the train list: your station, favorite stops, the destination. | `TrainColumn` |
| dayDivider | The row in the train list where the date changes: the day's words between two lines. | `TrainList.Slot.Kind.dayDivider` |
| trainDivider | The row in the train list where the route changes ("From here: to 33rd via Hob"), its two lines in PATH's line colours. | `TrainList.Slot.Kind.trainDivider`, `TrainList.Row.Kind.trainDivider` |
| Banner | A coloured notice above the train list (an issue, a suspended or quiet line, the holiday note, the old-schedule warning). Never "strip". | `IssueBanner`, `TrainBanners` |
| Footer (pinned footer) | What a tab pins over the bottom of its page, above the tab bar: today Cancel and Save, two glass capsules. Never "bar" or "toolbar". | `PinnedFooter`, `pinnedFooter(id:isShown:buttons:)` |
| Draft | A change the app shows at once and has not stored: a preset's unsaved edits (each preset keeps its own), or a From station picked by hand with location on. Save stores it; Cancel, or leaving the Trains tab for a station, lets it go. | `PresetDesk`, `StationDraft`, `StationPick` |
| Stretch | A run of stops PATH names by its two ends ("between HAR, JSQ", "NWK-HAR"): the two ends and every stop between them on each line that calls at both. | `IssueEffect.stretches` |
| Closed / Suspended | The two status words: "Closed" for a station PATH has closed or trains pass, "Suspended" for a line or a stretch that is not running. | `IssueEffect.closedWord`, `suspendedWord` |
| Service | What a train runs as: one of PATH's four lines, or Journal Square – 33rd Street by way of Hoboken, which is drawn in two lines' colours. | `PathService`, `PathLine` |
| Live | A time from PATH's feed rather than the schedule. Only the next train or two per line. | `isLive`, `RealtimeFeed` |
| Schedule | PATH's published weekday, Saturday and Sunday train times. The one word for it: the app, the site and these docs never say "timetable" (decided 2026-11-29; the word survives in code names). | `ScheduleData`, `TimetableArchive`, `WebTimetableImporter` |
| Day type | Which of the three schedules a day runs on, including what was learned for holidays. | `DayTypeLog` |
| Issue | Something PATH has announced about its service, open or ended. The one word for it where a rider reads; "alert" is only PATH's feed and its code. | `Issue`, `IssueLog`, `PathAlert` |
| Kind | What an issue is about: delay, suspension, planned work, elevator or escalator, notice. | `IssueKind` |
| Muted | A kind that is listed but not counted on the badge, shown as a banner on Trains or shown on the widgets. A big issue whose kind is only "Notice" (a closed station) is never silenced by muting Notices. | `mutedKinds` |
| Warning sign | The one mark the widgets show when something is wrong: an outline triangle for a small issue or a short delay (10 to 29 minutes), a filled one for a big issue or a long delay (30 or more). No sign means nothing is wrong. It replaced "?", "!" and "~" on 2026-12-02. | `DelayLevel`, `WarningSign`, `Issue.severity` |
| Small issue, big issue | Big: PATH's words say suspended, no service, not running, bypassing a station, single-tracking, or a station closed. Small: any other issue about your line or station. | `IssueWording.bigWords` |
| Station issue, line issue | A station issue names the station you leave from. A line issue is on your way to a destination: it names a line that runs there and no stop, or a stop (or a stretch) your trains call at on the way; a line named with stops that are all off your way is not yours. Read from PATH's wording. | `IssueMatcher.place`, `IssueEffect.answer(from:to:)`, `Board.stationSign` |
| Top row | The Rectangle's first row: "From J Sq" at the left, the last update and the refresh symbol at the right. | `BoardHeader`, `WidgetStyle.showsHeader` |
| Number of trains, number of lines | The two steppers that lead Train Format and Line Format. Trains at 8 on the Rectangle means as many as fit. | `WidgetStyle.maxTimes`, `WidgetStyle.lines`, `InlineLook.lines` |
| Fill the room | One line carrying on over the rows the other lines would have had. | `WidgetStyle.fillsRoom`, `Board.fillRows` |
| Major holiday | One of eleven US holidays taken to run the weekend (Sunday) schedule when nothing has been learned about the day. | `Holiday.isMajor` |
| Look | Everything about how a widget appears. Save writes the look of the preset being viewed, for the shape showing; each preset keeps its own unsaved changes until then. | `WidgetLook`, `RoundLook`, `InlineLook` |
| Preset | A named look to start from. | `WidgetPreset` |
| Guide | A popup that explains before an action, with "Don't show this again". | `Guide` |
| Welcome note | The guide shown when the app opens. | `Guide.welcome` |
| Sheet | The app's own card over one tab, half or full height. | `appSheet` |
| Popup | The small centered card: a date, a guide. | `AppSheetStyle.popup` |
| Fold card | A titled group that folds away. | `FoldCard` |
| Brand colour | PATH's logo blue. | `AccentColor`, `Theme.Colors.brand` |
