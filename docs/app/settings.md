# Settings

> **Code:** `SettingsSheet` (`PathGlance/Features/Widget/SettingsSheet.swift`) · its words and rules `SettingsText` (`SettingsText.swift`) · `LinesPreferredRows`, `ReorderDrag`, `MutedKindRows` (`Features/Widget/Sheets/`) · `TimetableArchiveView`, `ScheduleContentView`, `DayTypeLogView` (`ArchiveViews.swift`), `DayTypeText` · `AppInfo`, `AppOrigin` (`PathGlance/App/AppInfo.swift`) · `AppModel.restoreDefaults`, `AppModel.textSize` · `SharedStore.Kept`

## Summary

- Settings is a [sheet](../shared/components.md#sheet) opened by the gear button at the top right of the Widget tab. It holds everything that is not about how the widgets look.
- It is a column of [fold cards](../shared/components.md#fold-card), 12 apart, then one red button. Top to bottom: **Preferences**, **Lines preferred**, **Schedule**, **Text size**, **Header blur** (the header effect and its blur), **Learned day types** (only when there are any), **Support the app** (not in the App Store copy), **About**, **Restore defaults**.
- The sheet's title is "Settings"; it has no subtitle. No row is only text: what a row is set to sits on a second line under its title.
- Almost every row explains itself on a [press and hold](../shared/components.md#explanations-on-a-press-and-hold). The words are given below as **Hold:** title, then the tips.
- Every label and line of text is given here exactly. Text that depends on state comes from `SettingsText`, which is plain and unit-tested (`WidgetAndSettingsWordsTests.swift`, suite "What the Settings sheet says").
- What each setting is stored as is in [Storage](../shared/storage.md); this doc names the key.

## Opening and closing

- **Opens:** the round `gearshape` button on the Widget tab's title row (label "Settings", `settingsButton`). It opens at half height; pull up for full.
- **Closes:** the X, a tap on the dim, a pull down, and a second tap on the Widget tab in the tab bar.
- **On opening** the sheet tidies the list of stored schedules (entries that hold the same trains are folded into one), reads it, and looks whether any day type has been learned.
- A [guide](welcome-and-guides.md) raised from inside Settings shows over the sheet, and the sheet is still there when it closes.
- "Welcome note" under About shows the note over the sheet. "Widget legend" closes the sheet: it resets the Widget tab (as a second tap on the tab does), which closes Settings and scrolls the tab to its top, where the legend is.

Which groups are folded is remembered (`foldedSections`). On a fresh install all are open except Lines preferred.

## Preferences

Fold id `settings-preferences`. Folded, it shows the station's short name ("J Sq"). Three rows with a hairline between them.

### From

**With location on, picking a station here is a pick that waits for Save** on the Trains tab ([Trains](trains.md#title-from-journal-square), 2026-12-11): the row shows the picked station at once, and the widgets change when Save is tapped. Without location it is stored at once, as before.

- **Title:** "From \<station\>", the full name ("From Journal Square"). At its end `chevron.up.chevron.down`. `settingsFrom`.
- **Second line** (`SettingsText.stationDetail`):

| The phone | No station picked | A station picked |
|---|---|---|
| Is far from PATH | "You are far from PATH. Showing \<station shown\>." | "Chosen by you. You are far from PATH." |
| Knows the nearest station | "Follows your location. Nearest now: \<nearest\>" | "Chosen by you. Nearest: \<nearest\>" |
| Knows no nearest station | "The default station. Allow location to follow the nearest." | "Chosen by you." |

- **Tap:** opens the [station menu](../shared/components.md#station-menu) as a popover on the row. Everything about choosing a station and starring favorite stops is there.
- **Hold:** "From". "The station the widgets and the Trains tab start from." "With location allowed, it follows the nearest station unless you pick one." "The star beside a station makes it a favorite stop."
- **Stored:** `manualStation` in the shared store (none means follow the nearest); the default with no location is Journal Square.

### Location access

- **Title:** "Location access". `locationAccess`.
- **Second line, and what a tap does** (`SettingsText.locationDetail`, `canAskForLocation`, `locationStep`):

| Access now | Second line | Chevron | A tap (`LocationStep`) |
|---|---|---|---|
| Never asked | "Not asked yet. Tap to allow." | yes | `request`: the system asks for access while using the app |
| While using, and Always not yet asked for | "While using the app. Tap to allow Always, so the widgets follow you." | yes | `requestAlways`: the app notes that it has asked (`askedForAlways`), and the system asks for Always |
| While using, and Always already asked for | the same | yes | `openSettings`: the app's page in the Settings app |
| Refused | "Off. Tap to turn it on in Settings." | yes | `openSettings` |
| Always | "Always allowed." | no | `nothing`: the row is disabled |
| Restricted on this phone | "Restricted on this phone." | no | `nothing`: the row is disabled |
| Anything else | "Unknown." | yes | `nothing` |

- The system shows each of its two questions once, so after that the only way is the Settings app. That is why the app remembers having asked for Always.
- **The system's own questions** carry these two sentences (the app target's build settings): while using, "PathGlance uses your location to show trains from the nearest PATH station."; always, "PathGlance keeps the lock screen on your nearest PATH station as you travel."
- **Hold:** "Location access". "While using: the station updates when the app or a widget refreshes." "Always: it also updates in the background as you reach a station."
- The same question is also asked after the welcome note and from "Use my location" in the station menu: see [the location step](welcome-and-guides.md#the-location-step-welcome-location).
- **Tested:** `theLocationRowSaysWhereAccessStands`, `iosIsAskedOncePerStepAndThenItIsTheSettingsApp`.

### Muted issues

- **Title:** "Muted issues". At its end `chevron.right`, or `chevron.down` while open. Value for the screen reader "Expanded" or "Collapsed". `mutedIssues`.
- **Second line** (`SettingsText.mutedDetail`): the muted kinds in the app's own order, separated by commas ("Delays, Elevator and escalator notices"), or "None. Every kind counts."
- **Tap:** opens the kinds in place, under the row and set in by 12, in 0.5 s; a second tap closes them. It always starts closed.
- **Hold:** "Muted issues". "A muted kind stays in the Issues tab but leaves its badge, the banners and the lock screen widgets."
- **The kinds** are five round [check rows](../shared/components.md#check-and-radio-rows), each with its symbol before its name, ticked when muted:

| Row | Symbol | Identifier |
|---|---|---|
| Delays | `hourglass` | `mute-delay` |
| Suspensions | `xmark.octagon.fill` | `mute-suspension` |
| Planned work | `wrench.and.screwdriver.fill` | `mute-plannedWork` |
| Elevator and escalator notices | `figure.stairs` | `mute-elevator` |
| Notices | `megaphone.fill` | `mute-other` |

- **Ticking a kind** (muting) asks first with the `mute-issues` guide, the same one an issue's own sheet raises. **Unticking** just happens, except for elevator notices, which ask with `unmute-elevator` because they start muted for a reason. Both are in [Guides](welcome-and-guides.md#guides-before-an-action) (`IssueKind.muteStep`).
- **Hold on a kind** (`SettingsText.muteTips`): "Mute \<kind, lower case\>" ("Mute delays"). "Checked: these stay in the Issues tab but leave its badge, the banners on Trains and the lock screen widgets." Then for delays "Muting delays also hides the warning signs for late trains.", and for every other kind "Elevator notices start out muted."
- **Stored:** `mutedIssueKinds` in the shared store. A fresh install has elevator notices muted.

## Lines preferred

Fold id `settings-lines`; the one group that starts folded. Folded, it shows the lines not hidden, in order, by short name ("33rd, WTC, J Sq, Hoboken, Newark"), or "None" (`SettingsText.linesDetail`).

One row per line: every terminal a train can be bound for, five in all. The standard order is 33rd Street, World Trade Center, Journal Square, Hoboken, Newark (`BoardRules.terminals`).

**A row.** A round check row "Trains to \<station\>" (`line-<name>`), ticked while the line is shown, and at the row's end, 2 from it, the drag handle: `line.3.horizontal`, `body` semibold, `secondary`, in a 40 × 44 touch area (`lineHandle-<name>`).

**What the list does.** The order leads the destination tabs on Trains, the Rectangle widget's rows and the Round widget's first line. Unticking hides a line from all three. The order never adds a line to a station: it only arranges the lines the station's own rules give it, and a station whose only line is hidden still shows it.

**Ticking and unticking.** Ticking a hidden line shows it at once. Unticking asks first with the `hide-line` guide ([Guides](welcome-and-guides.md#guides-before-an-action)).

**Hold:** "Trains to \<station\>". "Drag the handle to put the line you care about first. The first line leads the tabs and the widgets." "Off: these trains leave the widgets and the tabs on Trains." "A station whose only line is turned off still shows it."

### Reordering by drag

The handle is the only part that drags; the drag starts the moment a finger lands on it (no hold, no travel needed).

1. When the drag begins, the row's place in the list is noted (`start`) and the row is lifted: a rounded rectangle of `tertiarySystemFill` (corners 10) lies behind it and it is drawn above the others.
2. As the finger moves, the place the row wants is **`start` + (how far the finger has travelled down ÷ one row's height), rounded to the nearest whole row, held inside the list** (`ReorderDrag.wanted`). Up is negative.
3. Whenever that is another place than the row has, the row is taken out and put in there, and the rows between shift by one in 0.25 s (`Theme.Motion.row`), with a selection tick from the phone.
4. The row stays under the finger: it is drawn offset from the place the layout has just given it by **the finger's travel − (places moved × the row's height)** (`ReorderDrag.offset`).
5. When the finger lifts (or the system takes the drag away), the row settles into its place in 0.25 s and the order is saved, once. The widgets are told to reload once, not at every step.

A row's height is measured from the rows themselves (about 48).

**Worked examples** (suite "A row dragged by its handle", row height 48, four rows):

| Start | Travel | Wanted place |
|---|---|---|
| 0 | 0 | 0 |
| 0 | 23 | 0 |
| 0 | 25 | 1 |
| 0 | 96 | 2 |
| 0 | 900 | 3 (the last) |
| 2 | −48 | 1 |
| 2 | −900 | 0 (the first) |
| 3 | 48 | 3 |

Moving "a" to place 2 in a, b, c, d gives b, c, a, d; moving "d" to place 0 gives d, a, b, c. Dragged 60 from place 0, once the layout has moved the row one place it is drawn 12 below its new place; before the layout moves it, 60 below its old one.

**Without dragging.** The screen reader offers two actions on the row, "Move up" and "Move down", which swap it with its neighbour (`ReorderDrag.stepped`; nothing happens at the list's ends) in 0.30 s. The handle is labelled "Reorder trains to \<station\>" with the hint "Drag up or down".

**Stored:** `lineOrder` and `hiddenTargets` in the shared store, which the widgets read. A stored order is made whole when read: anything that is not a terminal is dropped and a missing terminal is added at the end.

## Schedule

Fold id `settings-schedule`. Folded, it shows the schedule's name, or "None".

| Row | What it shows | Notes |
|---|---|---|
| "Last updated" | When the schedule was downloaded, as "Nov 26, 2026 at 9:04 PM", in New York time whatever zone the phone is in | Only with a schedule on the phone. Label at the left, value at the right, 11 above and below. `scheduleUpdated` |
| "Schedule" | PATH's own name for it, such as "Effective November 16, 2026" | Only when the schedule has a name. `scheduleVersion` |
| "Update schedule now" | In brand. A spinner at its end while a download runs, and the row is disabled until it ends. | Downloads the schedule from PATH's website and then reads the list of stored schedules again. `updateSchedule` |
| The last error | The download's error message, `footnote`, red | Only after a failed download; cleared by the next good one |

**Hold on "Update schedule now":** "Schedule". "Read from the schedules on PATH's website." "Checked about once a day, in the background and when you open the app." "If a check fails, the last good schedule stays in use."

How the schedule is downloaded, checked and refused is in [Data](../shared/data.md).

### Earlier schedules

Only when more than one different schedule has been stored (one alone is the one already named). A small heading, "Earlier schedules" (`subheadline` semibold, `secondary`, 12 above), then one entry per stored schedule with a hairline after each:

- PATH's name for it (`subheadline` semibold);
- "In use \<first day\> – \<last day\>", the days as "Sat, Nov 21, 2026" (`caption`, `secondary`);
- "\<n\> station departures a week" (`caption`, `secondary`).

**Hold:** "Earlier schedules". "Each different schedule the app has read from PATH, and the days it was in use." "Downloading the same schedule again does not add to the list."

With nothing stored the list reads "No schedule downloaded yet."

**In a debug build only**, an entry is a button with a chevron and opens in place (0.35 s) to show what the schedule holds, set in by 12 (`storedSchedule-<id>`, `storedScheduleContent`): for each of Weekday, Saturday and Sunday, a line per direction of each of the four lines, "\<from\> to \<to\>" over "5:05 AM to 1:35 AM · 96 trains · up to 12 an hour" (first train, last train, how many, the most in one hour). A release build shows the entries as text. A port can leave this out.

**Tested:** `PreviewAndMenuTests.swift`, suite "The archive's words", `aKeptScheduleSaysWhenItWasInUseAndHowBigItIs` ("In use Sat, Nov 21, 2026 – Fri, Dec 4, 2026", "12345 station departures a week").

## Text size

Fold id `settings-text`. The card's title carries the setting's name, **folded and open alike** ("Phone size", "+1"; `FoldCard.showsValueWhenOpen`), and the name follows the knob.

The app follows the phone's text size; this moves the app's text up to three steps larger or smaller than that. The arithmetic and the sizes are in [Design tokens](../shared/tokens.md#the-apps-own-text-size).

- **The slider** is the same stepped `SliderRow` as [Header](#header)'s Header blur slider (the owner, 2026-12-12: "make Text size's slider look and behave like the Header blur slider"): a small "A" (13 points) at its left end, a large "A" (24 points) at its right. Seven stops, −3 to 3, a step of 1, drawn on the track; it starts at 0. Label "Text size", value its name, `textSizeSlider`.
- **The app's text changes as the knob moves**, at every stop it crosses (decided 2026-12-13, the owner: "font changes was not causing any UI issues or lag, so leave it as is (and since this is Apple's default behavior, we'll also make it FolledoUI's default behavior with a param that applies it at the end)"; `SliderRow`'s default, `SliderApply.whileDragging`). The name beside the title follows it. A tap on the track, a VoiceOver step and the reset apply at once. **Replaces** text that changed only when the finger lifted (2026-12-12), chosen then for fear the sheet would be laid out again under the finger; the owner saw no lag either way.
- **Its name** (`AppModel.textSizeName`): 0 is "Phone size"; otherwise "+1", "+2", "+3", "−1", "−2", "−3" (a true minus sign).
- **"Reset to phone's text size"** under it (`SliderReset`, `restoreTextSize`): a row with `arrow.uturn.backward` at its end that sets the offset to 0. At 0 it is disabled and has no symbol. It has no second line (the owner, 2026-12-12; until then it was "Back to phone size" with a line saying how far from the phone's size the app stood).
- **Hold on the slider:** "Text size". "The app follows your phone's text size (Settings, Display & Brightness, Text Size)." "This makes the app's text larger or smaller than that, in steps. The text changes as you move the slider." "The lock screen widgets have their own Size option."
- **Stored:** `textSizeOffset` in the app's own settings, a whole number. A stored number outside −3 to 3 is brought back in when the app opens (9 becomes 3). The tab bar and the lock screen widgets do not follow it.
- **Tested:** `AppModelTests.swift`, `aStoredTextSizeOutOfRangeIsBroughtBackIn`; `PreferenceTests.swift`, `theAppFollowsThePhonesTextSize`, `textSizeStaysWithinWhatTheLayoutsTake`; `SliderStepsTests.textSizeHasSevenStopsAndAStepThatMakesNoSenseStillHasTwoEnds`, `theResetHasNothingToDoOnTheDefaultsOwnStop`. Seen in a picture; the slider was never dragged by a finger.

## Header

`HeaderBlur` (`DesignSystem/UI/Header/HeaderFadeStyle.swift`), `AppModel.headerBlur`, `SliderRow` (the owner, 2026-12-11: "0.35 definitely looks good and my prefered look. In Settings, use a slider instead but 0.35 is default value").

- A fold card under Text size, `settings-header-blur`, titled **"Header"** (`SettingsText.headerCardTitle`; decided 2026-12-13, the owner: "1h 2", the effect and the blur are one card about the header; **"Header blur" from 2026-12-12 to 2026-12-13**, and the slider inside keeps that name) with the value beside it, **folded and open alike** ("12.5%" with Custom at its default, "Apple's" with Apple's; `SettingsText.headerCardValue`, `FoldCard.showsValueWhenOpen`, since the slider itself shows no number). The name is the owner's ("Adjust header blur" until 2026-12-12) and a deliberate exception to labels that start with a verb.
- **First, which effect softens the headers** (decided 2026-12-13; the owner: "add a settings to let me test both HeaderFade and Apple's built in", then "put the effect choice in the same Settings section as Header blur"): two radios, **"Apple's"** (`headerEffect-system`; under it "Apple's soft edge. The slider is for Custom.") and **"Custom"** (`headerEffect-custom`; "The app's own fade, set by the slider."). Applied at once to every tab and sheet, and the lists keep their place (`HeaderEffect`, [UI](../shared/ui.md#glass-headers)). **Default Custom** (`Theme.Header.effect`; decided 2026-12-14, the owner now prefers our header view and `HeaderFade` over Apple's built-in for PathGlance), and **the switch stays visible to everyone**, in every build (decided 2026-12-14). Side by side: [UI › Apple's and Custom](../shared/ui.md#apples-and-custom-side-by-side); FolledoUI's own default is Apple's, **decided by the owner 2026-12-13** ("make sure FolledoUI has this HeaderView and FooterView that uses Apple's blur view by default but can use this custom BlurView"). Both effects are drawn by one `BlurView` ([Components](../shared/components.md#one-blurview-for-the-header-and-footer-containers-2026-12-13)). A press and hold on each explains it (`SettingsText.headerEffectTips`). Words: `SettingsText` (tested in `theHeaderCardOffersApplesThenCustomAndSaysTheSliderIsForCustom`).
- **Under Apple's the slider and its reset are dimmed and do nothing** (disabled): the system's effect has no strength. This is an exception, at the owner's word ("dim it with a one-line note under Apple's"), to rows that wait for another choice not being greyed out.
- Then the slider: a slider (`headerBlurSlider`) with "Sharper" at its left end and "Softer" at its right. **Range 0.05 to 0.45 in steps of 0.025, default 0.125, the theme's softness: half as soft as Apple's look, which stands in the middle at 0.25** (seventeen stops; decided 2026-12-14, the owner: Custom's softness is "a parameter the client sets once in its theme; if the client doesn't set it, the default is half as soft as Apple's"; PathGlance sets none, so `Theme.Header.softness` is `HeaderBlur.packageDefault`). From 2026-12-13 to 2026-12-14 the default was 0.25, Apple's look, in steps of 0.05; before that 0.15 to 0.70, default 0.35, on another shape of fade. The value is how far into the system's blur the top of each tab's and each sheet's header goes ([Components](../shared/components.md#the-numbers)); the tint does not change.
- **Both ends can be reached, and read 15% and 70%** (fixed 2026-12-12; `SliderSteps`). The owner: "I cant put it all the way to the right, theres a small gap". The system's slider was run on the values themselves, and 0.15 to 0.70 by 0.05 is not a whole number of steps as binary numbers (10.99…), so it stopped at 65%. It now runs on the stops, 0 to 11, and each stop is turned into its value.
- **"Reset to default"** under the slider (`SliderReset`, `restoreHeaderBlur`; the owner, 2026-12-12): sets the default, 12.5%, at once (25% until 2026-12-14). At the default it is disabled and has no symbol, as Text size's reset is.
- **While the knob is dragged, only the knob and the "35%" beside the title move; the headers and the stored value change when the finger lifts** (decided 2026-12-12; since 2026-12-13 a parameter, `SliderRow(applies: .onRelease)`, set by this card alone; `SliderDraft`, [Components](../shared/components.md#slider-row)). A tap on the track or a VoiceOver step applies at once. Until then every stop the knob passed was stored and redrew every screen: `AppModel.headerBlur` is published to all three tabs and the whole sheet, the value was written to the preferences, and every header on every page set its eight blur layers up again, twelve times across the slider. That was the lag. The card is a view of its own now (`HeaderBlurCard`), so a drag redraws the card and nothing else.
- It applies to every header of the three tabs, the Widget tab's strip included, and to every sheet's header (`EnvironmentValues.headerBlur`, set once at the root), and to any fade drawn behind the tab bar or a footer, which is off by default ([Components](../shared/components.md#behind-the-tab-bar)).
- **The effect is stored** under `headerEffect` (`system` or `custom`); anything else reads as the default. Tested: `AppModelTests.theHeaderEffectIsStoredAndRestored`.
- **Stored** in the app's own preferences under `headerBlur` (a decimal number). A stored value outside the range or off a step is brought to the nearest stop when read; anything that is not a number is the default, 0.125 (`HeaderBlur.clamped`).
- **Restore defaults returns it to 0.125 and the effect to Custom** and removes the stored keys (the old one too).
- **A value kept on the old scale moves once, keeping its distance from the default** (2026-12-13; `HeaderBlur.migrated`, `AppModel.loadHeaderBlur`): the old default 0.35 becomes 0.25, Apple's look (the default when that scale came in), 0.50 becomes 0.40, anything past the new range its end. Taken over resetting everyone, so a choice made on the phone stays a choice. Tested: `aBlurKeptOnTheOldScaleMovesOnceKeepingItsDistanceFromTheDefault`.
- No note under the row. A press and hold explains it: "How strongly the top of each tab and sheet blurs what scrolls under it. The headers change when you let go of the slider." / "Sharper lets more show through; softer hides it more. Reset to default brings it back to 12.5%."
- VoiceOver: "Header blur", value "12.5%" at the default.
- Tests: `HeaderFadeTests.theBlurIsASettingWithARangeAStepAndADefault`, `anotherBlurChangesNothingElseOfAStyle`, `AppModelTests.theHeaderBlurIsStoredBroughtIntoRangeAndRestored`, `SliderStepsTests.bothEndsOfTheHeaderBlurCanBeReachedAndTheDefaultAndApplesLookAreStops`. Seen in a picture of the sheet; the slider was never dragged by a finger.
- Until 2026-12-11 a debug-only card offered two blurs, 0.5 and 0.35, to compare; it is gone.

## Learned day types

Fold id `settings-daytypes`. **Hidden until at least one day has been recorded.** It has no folded value.

What it is: for each day the widgets have seen live trains on, which of the three schedules (Weekday, Saturday, Sunday) PATH really ran, worked out by comparing live arrivals with each. That is how a holiday is recognised. How it is learned is in [Data](../shared/data.md#day-types-and-holidays).

**One entry per day**, with a hairline after each. An entry is a button (`dayType-<yyyymmdd>`, value "Expanded" or "Collapsed") with a chevron at its end (`chevron.right`, `chevron.down` when open):

- **The date**, "Thu, Nov 26, 2026" (`subheadline` semibold), and beside it the holiday's name when the day is one (`caption`, orange).
- **A summary** (`DayTypeText.summary`, `caption`), in `secondary`, or in orange when the day ran another schedule than its usual one:

| The day | Summary |
|---|---|
| Too few live trains seen | "Not enough live trains seen to tell" |
| Ran its usual schedule | "Ran the Weekday schedule, as usual" |
| Ran another | "Ran the Sunday schedule, not the usual Weekday" |

**A tap opens the entry in place** (0.35 s); a tap on another closes the first; a second tap closes it. Open, set in by 12, in `caption` and `secondary`, 4 apart (`dayTypeDetail`, `DayTypeText.details`):

1. Always: "How far live trains were from each schedule, on average: Weekday 5.0 min, Saturday 4.0 min, Sunday 0.8 min. From 100 live arrivals." (one decimal each).
2. Then one of:
	- too few to tell: "At least 40 live arrivals are needed before the app decides.";
	- the usual schedule: "Nothing changed: the Weekday schedule is the usual one for this day.";
	- another schedule: "Sunday schedule against the usual Weekday:" followed by one line for each direction of each line that differs, such as "J Sq to 33rd: 96 trains, not 180, first at 5:05 AM, not 4:50 AM, last at 1:35 AM, not 1:50 AM, up to 6 an hour, not 12" (only the parts that differ), or "…: 40 trains, where the Weekday schedule has none"; or, when nothing differs, "The two schedules run the same trains on every line."

**Hold anywhere in the list:** "Learned day types". "Each day's live arrivals are compared with the weekday, Saturday and Sunday schedules." "The closest one is taken as the schedule PATH ran that day." "That is how a holiday is recognised, and what next year's holiday starts from." "Tap a day to see how it differed from its usual schedule."

**Tested:** suite "The archive's words": `aLearnedDayIsHeadedWithItsDate`, `onlyADayThatRanAnotherScheduleIsMarked` (Thanksgiving 2026, nearest the Sunday schedule: marked), `aRowThatOpensInPlaceClosesOnASecondTap`.

## Support the app

Fold id `settings-support`. No folded value. **Shown in development and TestFlight copies; hidden in the App Store copy**, which leaves the links to the website, because links to outside payment are only allowed on some storefronts (`AppInfo.showsSupport`).

A line of text, `footnote` and `secondary`: "PathGlance is free and made in spare time. A tip is welcome, never needed." Then four [link rows](../shared/components.md#other-rows), each opening its page outside the app (the mark at its end is `arrow.up.right`):

| Row | Symbol, colour | Opens | Identifier |
|---|---|---|---|
| Buy Me a Coffee | `cup.and.saucer.fill`, yellow | `https://buymeacoffee.com/samuelfolledo` | `donate-coffee` |
| PayPal | `p.circle.fill`, blue | `https://paypal.me/samuelfolledo` | `donate-paypal` |
| Venmo | `v.circle.fill`, indigo | `https://venmo.com/u/samuelfolledo` | `donate-venmo` |
| Cash App | `dollarsign.circle.fill`, green | `https://cash.app/$SamuelFolledo` | `donate-cashapp` |

**Hold on the group:** "Support the app". "Each one opens outside the app." "Nothing in the app is locked behind a tip."

### Where a copy came from

Whether the group shows depends on where this copy of the app was installed from (`AppInfo.distribution`):

| The copy | Counts as | Tip links |
|---|---|---|
| A debug build, or any build in a simulator | development | shown |
| A release build the store says was issued for Xcode testing | development | shown |
| A release build issued by the store's sandbox | TestFlight | shown |
| A release build issued by the store itself | App Store | hidden |
| A release build the store has not answered for yet, or whose answer could not be verified | App Store | hidden |

**iOS:** the store is asked once at launch (StoreKit's `AppTransaction.shared`, and only a verified answer counts); a debug build or a simulator does not ask. The answer comes a moment after launch, and until then a release copy counts as the App Store's, so nothing disallowed can flash. No purchase is involved. A port needs its own way to tell a store build from a test build (on Android, the installer package and whether the build is debuggable; on the web there is no store, so the links can always show).

**Tested:** `AppInfoTests.swift`, `theStoreIsAskedOnceAndOnlyByAReleaseCopyOnAPhone` and the tests beside it; `linksPointAtTheSiteAndEveryDonationIsSecure`.

## Preset strip peek (debug builds only): removed

From 2026-12-13 to the same day's evening a debug card compared three ways for the preset strips to show their peeks beside the island ("As built", "Fade at the island", "Equal on screen"). The owner chose **Equal on screen**, which is now how the strips rest ([Components: Carousel](../shared/components.md#carousel)); the card and the other two ways were removed (decided 2026-12-13).

## Widget room (debug builds only)

`SettingsText.roomRow`, `LockScreenRoom.report` (2026-12-11). A card above About, in debug builds only (`settings-debug-room`, rows `debugRoom-rectangle`, `debugRoom-round`): for the Rectangle and the Round, what the widget last measured for its room, the screen width that measurement is tagged with, and whether it was believed or the slot's share is used. "Measured 156 × 60 on a 440-point screen. Believed: the previews use it (slot 172 × 76)." / "… Not believed for this screen's slot 160 × 72: the previews use the share, 145 × 57." / "Nothing measured yet: the widget has not been drawn on this phone. …" Inline has no slot of its own and no row. Not seen on screen: the probe cannot open the Settings sheet.

**What it is for, in plain words** (the owner asked, 2026-12-13). Apple publishes the size of each lock screen slot (172 × 76 for the Rectangle on a 440-point phone, 76 × 76 for the Round) but not the margin iOS keeps inside it, and the in-app previews have to be drawn at the size the widget's own view really gets. So each widget notes the size it is laid out in whenever iOS draws it (`SharedStore.noteRoom`), and this card shows what was noted. A note is **believed** only when it could be the lock screen's: taken on a screen of this width, no larger than the slot and at least two thirds of it each way (the widget gallery and other places draw the same view at other sizes). Believed, the previews use it; otherwise they use the slot's share (156 × 60 here, from the owner's lock screen photo of 2026-12-02).

- **On the owner's phone, 2026-12-13:** Round measured 60 × 60, believed (the slot less 8 at each side, the same as the photo). Rectangle measured **158 × 36, not believed**: 36 is under two thirds of 76. **Cause:** the Rectangle's note was laid behind the widget's content (`.background`), so it measured the content (two lines of trains, 36 high), not the room; the width was right because the lines run the full width. The Round's was right by luck: its circle fills the room. **Fixed (2026-12-13):** both notes are now a layer under the content in a `ZStack` that takes all the room iOS offers (`RoomNote` in `PathGlanceWidget.swift`), with the content centred over it as before. The next time iOS draws the Rectangle it should note about 158 × 60. **Not verified:** only a real lock screen draws the widget at its lock screen size.
- **"Copy these numbers"** (`debugRoomCopy`, `SettingsText.roomCopy`): one tap puts the screen's size and every row on the clipboard, to paste into a message (2026-12-13), so the owner does not type them.
- **Other screen sizes cannot be measured from here.** The simulator has a lock screen, but adding a widget to it is done by hand in its own editor; nothing a test can drive, and WidgetKit's previews draw the view at a size Xcode chooses, not the lock screen's. A phone of each width (or its simulator with a widget added by hand) and this card's copy is the way.
- **Inline is guessed, not measured** (`InlineRoom`: the screen's width less 28 at each side, a 22-point font). An inline widget is one line of text that iOS lays out in its own font; iOS draws only its text and one image, so a layer that measures is never laid out, and nothing can be noted. Proposed: keep the guess, and check it by the presets that fill the line (Three trains, Two lines) against the lock screen ([watchlist](../watchlist.md)).

## About

Fold id `settings-about`. Folded, it shows the version, "1.0 (3)".

Seven link rows, then a block of text.

| Row | Symbol, colour | End mark | What a tap does | Identifier |
|---|---|---|---|---|
| Email the developer | `envelope.fill`, brand | `chevron.right` | Opens the mail app with an email to the developer, subject "PathGlance feedback" | `emailDeveloper` |
| Report a problem | `ladybug.fill`, red | `chevron.right` | Opens the mail app with a filled-in problem report (below) | `reportProblem` |
| Share the app | `square.and.arrow.up.fill`, teal | `chevron.right` | The system's share sheet with the website's address | `shareApp` |
| Help | `questionmark.circle.fill`, orange | `arrow.up.right` | Opens `https://samuelfolledo.com/apps/pathglance/support.html` | `helpPage` |
| Privacy policy | `hand.raised.fill`, gray | `arrow.up.right` | Opens `https://samuelfolledo.com/apps/pathglance/privacy.html` | `privacyPolicy` |
| Welcome note | `hand.wave.fill`, brand | `chevron.right` | Shows the [welcome note](welcome-and-guides.md#welcome-note-welcome), silenced or not | `welcomeNote` |
| Widget legend | `list.bullet.rectangle.fill`, gray | `chevron.right` | Brings back the legend on the Widget tab, closes Settings and takes that tab to its top ([Widget](widget.md#legend)) | `widgetLegendRow` |

The website is `https://samuelfolledo.com/apps/pathglance/`.

**Holds:**

- Email the developer: "Email the developer". "Questions, ideas, or a hello." "Opens your mail app with the app version filled in."
- Report a problem: "Report a problem". "Opens an email with your station, schedule and location access filled in." "For one wrong train time, press and hold that train on the Trains tab instead."
- Privacy policy: "Privacy". "Your location stays on this phone." "No account, no ads, no tracking." "The app only reads schedules, live times and issues from PATH's website."
- Welcome note: "Welcome note". "What is live, what is the schedule, and who makes the app." "The note shown when you first opened the app."
- Widget legend: "Widget legend". "What each mark in the lock screen widgets means." "Shows it again on the Widget tab, under the preview."
- Share the app and Help have none.

### The two emails

Both are `mailto:` links to the developer's address (`AppInfo.developerEmail`), built by `AppInfo.email`: a subject, and a body that is the given text, three line breaks, then the details one per line, always ending with the app and the system:

```
<body>


<detail lines>
App: PathGlance 1.0 (3)
iOS: 26.0
```

- **Email the developer:** subject "PathGlance feedback", an empty body, no details.
- **Report a problem:** subject "PathGlance: problem report"; the body is "What happened:", two empty lines, "What you expected:"; and three details (`SettingsText.reportDetails`):
	- "Station: Newport (nearest)", the "(nearest)" only when no station was picked;
	- "Location access: " and one of "Not asked", "Restricted", "Denied", "While using", "Always", "Unknown";
	- "Schedule: " and the schedule's name, or "none".

A port writes its own platform and version in place of the "iOS:" line.

**Tested:** `aProblemReportSaysWhatAFixUsuallyNeeds`; `AppInfoTests.swift`, `emailGoesToTheDeveloperWithTheVersionAttached`.

### Version and disclaimer

The last thing in the group, nothing to tap, 8 above and below:

- "Version 1.0 (3) · Samuel Folledo" (`subheadline` semibold, `appVersion`): the version as on the store, the build number in brackets (`AppInfo.versionText`), a middle dot, the developer.
- Under it, `footnote` and `secondary`: "An independent app. Not affiliated with, endorsed by, or sponsored by the Port Authority of New York and New Jersey or PATH." (`AppInfo.disclaimer`)

**Hold:** "Version". "The version, then the build number in brackets." "Mention it when you report a problem."

**Tested:** `versionTextShowsTheBuildInBrackets` (version "1.2", build "34": "1.2 (34)").

## Restore defaults

Not a fold card: one card (16 of padding) holding the words "Restore defaults", centered, in red. The whole card is the button. `restoreDefaults`.

**Hold:** "Restore defaults". "Puts every setting back the way a fresh install has it." "You can keep favorite stops and lines, muted issues or the lock screen presets." "Always keeps the schedule, the issue history and what the app has learned about holidays."

**A tap always asks**, with the `restore-defaults` guide, which cannot be silenced because it cannot be undone. Its words are in [Guides](welcome-and-guides.md#guides-before-an-action). It carries three boxes, all unticked every time it opens:

| Box | Keeps (`SharedStore.Kept`) |
|---|---|
| "Keep favorite stops, line order and hidden lines" | `favoriteStops`: the favorite stops, the order of Lines preferred, which lines are hidden, and which favorite columns are hidden on Trains |
| "Keep muted issues" | `mutedIssues`: the muted kinds |
| "Keep lock screen presets" | `presets`: for all three widgets, the look in use, which preset is chosen, the edits saved to each preset, and the line the Round and the Inline widget follow |

On **Restore** (red), exactly this happens (`AppModel.restoreDefaults`, `SharedStore.restoreDefaults`):

| What | Goes back to | Unless |
|---|---|---|
| The station to start from | Following the nearest (Journal Square with no location); a station a widget's line sent the app to is left too | never kept |
| Favorite stops | None | the first box |
| Hidden columns of the train list | None | the first box |
| Lines preferred: order, hidden lines | The standard order, none hidden | the first box |
| Muted issues | Elevator notices only | the second box |
| All three widgets' looks, the chosen presets and their edits, the Round and Inline lines | The first built-in preset of each shape, no edits, no line of their own | the third box |
| Text size | Phone size (0) | never kept |
| The header's blur and effect ([Header](#header)) | 0.125 and Custom, and the stored keys are removed | never kept |
| A From station picked with location on and not saved | Dropped: the stored station shows | never kept |
| Folded sections | All open but Lines preferred | never kept |
| The Trains tab's look | The standard look | never kept |
| AM and PM in the train list | Shown | never kept |
| The Issues tab's view | By stop, not as a list | never kept |
| Where you last looked: the main tab, each station's destination on Trains, the line on Issues, the shape on Widget, Muted issues open ([Storage](../shared/storage.md#what-is-remembered)) | Forgotten: Trains, each first segment, closed. The tab showing stays until the next launch. | never kept |
| Banners put away today | All back | never kept |
| The Widget legend | Showing | never kept |
| The Widget tab's Live switch | Off (sample trains) | never kept |
| Using live times at all (`useRealtime`) | On | never kept |
| "Don't show this again" on every guide | Cleared: they all show again | never kept |
| "Not now" to the location question | Forgotten: the welcome note may ask again | never kept |
| Having asked for Always | Forgotten | never kept |

Then the widgets are told to reload. Unsaved edits on the Widget tab are dropped with the looks.

**Never touched:** the schedule and the stored earlier schedules, the issue history, the learned day types, and the system's own location permission.

The key names behind each line are in [Storage](../shared/storage.md).

**Tested** (`AppModelTests.swift`): `restoreDefaultsPutsEverythingBack` (and that a relaunch finds the same fresh install), `keepingFavoriteStopsAlsoKeepsTheLinesPreferred`, `keepingMutedIssuesKeepsOnlyThose`, `keepingPresetsKeepsEveryShapesLookAndLine`.

## What a port must replace

| iOS | What the user sees | A port needs |
|---|---|---|
| The system's location permission, asked in two steps (while using, then always) and shown once each | A system dialog with the sentence above; after a refusal the app can only send you to the Settings app | Its platform's permission flow mapped onto the same rows: not asked, while using, always (background), refused, restricted. The web has one step and no "always". |
| `UIApplication.openSettingsURLString` | The app's own page in the Settings app | The platform's app-settings screen; on the web, words saying where the browser's site permission is |
| StoreKit's `AppTransaction` | Nothing: it only decides whether Support the app shows | See [Where a copy came from](#where-a-copy-came-from) |
| `ShareLink` | The system's share sheet with the website's address | The platform's share sheet, or the Web Share API with a copy-link fallback |
| `mailto:` links | The mail app with a filled-in email | The same link works everywhere |
| The system's slider | A track with a round thumb, tinted with the brand colour, seven stops | Any slider that steps by 1 from −3 to 3 |

## Open questions

- Support the app has not been seen on a TestFlight build since the store check replaced the receipt's name ([decisions](../decisions/settings.md#d-20261203-05)).
