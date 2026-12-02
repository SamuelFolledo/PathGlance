# Widget and Settings

> **Where:** third tab; Settings is the sheet behind its menu button · **Code:** `WidgetView` (`PathGlance/Features/Widget/WidgetView.swift`), `SettingsSheet` (`SettingsSheet.swift`), `LinesPreferredRows` (`Sheets/LinesPreferredRows.swift`), `MutedKindRows` (`Sheets/OptionViews.swift`), `TimetableArchiveView`, `DayTypeLogView` (`ArchiveViews.swift`), `WidgetPreviewCard`, `RoundPreviewCard`, `PreviewFeed` · widgets: `PathGlanceWidget/PathGlanceWidget.swift` · data: `WidgetLook`, `WidgetPreset` (`Shared/WidgetSupport.swift`), `WidgetShape`, `RoundLook`, `RoundPreset`, `RoundFace` (`Shared/RoundWidget.swift`), `WidgetStyle` (`Shared/Board.swift`), `PresetBook` (`PathGlance/Data/PresetBook.swift`)

## Summary

- There are three lock screen widgets: **Rectangle**, which takes two slots, **Round**, which takes one, and **Inline**, above the clock (added 2026-11-29). iOS offers nothing wider than the rectangle. (decided 2026-11-26)
- The tab shows each as it will look, and everything that changes it. Underline tabs under the title pick the shape.
- Edits show in the preview at once but only reach the real widgets on **Save**; **Cancel** sits beside it, a labelled button (an unlabelled arrow until 2026-11-30). One Save sends all three shapes.
- A preset is a ready-made look. Changing anything changes the preset in hand, and Save keeps the change with that preset. There is no separate custom look. (2026-11-27)
- Everything that is not about the widgets' look is in the Settings sheet.

## Title and menu button

"Widget", small and centered, with the round menu button at its right. The button has room above the pinned preview. (decided 2026-11-23)

## Shape tabs

"Rectangle", "Round" and "Inline" as `UnderlineTabs`, the same tabs as the lines on Trains. The three shapes are pages side by side: tap a tab, or swipe anywhere under the carousel, and the page slides across. A swipe on the carousel moves the carousel instead. (decided 2026-11-26)

## Preview and presets

The preview is a carousel of the shape's presets (`Carousel`, see [UI](../shared/ui.md)): the chosen one in the middle with a blue outline and its name under it, its neighbours peeking in at both sides, dots under the row. Swipe, or tap a neighbour, to choose. It replaces the "Presets" row and its sheet. (decided 2026-11-26)

- **Each card is the widget itself**, drawn by the widget's own view at its real size and enlarged. All cards read one `PreviewFeed`. What they draw from is the [Live switch](#live-or-sample-trains)'s choice: sample trains, or this phone's trains now.
- **Nothing is drawn past the widget's frame:** each card clips to it, as the lock screen does. `RectangleFitTests` measures every Rectangle preset, and every font at every size with the options that add height, against both widget sizes (160 × 72 and 172 × 76). The owner saw the Large preset's text run past its card on 2026-12-02; no look measured taller than its widget, so that was not reproduced.
- **The chosen rectangle card behaves like the widget:** the top row refreshes, a line opens that destination's trains. Neighbours are pictures.
- **Edits stay with their preset.** An option changed while a preset is in the middle changes that preset: the card stays where it is and its name gains "· Edited". Save sends it to the widget and keeps it with the preset (`PresetBook.edits`, by preset id, one book per shape). A preset back at its built-in values has no entry. (decided 2026-11-27, replacing the Custom card of 2026-11-26)
- **Turning to another preset drops what was not saved** on the one left behind, with no question asked. Edits that were saved wait with their preset and show again when it is turned back to.
- **Restore preset**, the last row under each shape's settings, puts the preset in hand back to its built-in values. It is an edit like any other: the preview shows it at once, Save sends it, Cancel undoes it. It is greyed out when the preset has nothing to restore.
- **Taking over from older builds** (`PresetBook.resolve`): a saved look that matches no preset becomes edits on the first preset of its shape (Default, Minutes). The spare custom look those builds kept does too, unless the first preset is the one in use as built: what the widget shows is kept. The old keys (`customWidgetPreset`, `customRoundPreset`) are read once and removed.
- **Pinned:** the carousel stays under the tabs while the settings scroll beneath; a phone on its side has too little height for that, so there it scrolls with the rest. (decided 2026-11-23)
- **Station names are heavier than times:** the station in the header ("From **J Sq**: 9:04 PM") and each line's destination with its delay mark ("**33rd?**") are bold; the times stay medium (`WidgetFontStyle.nameWeight`, `BoardLine.nameLength`). It applies to both widgets, the previews and every preset. The lock screen keeps weights but not colours, which is why this is done with weight. (decided 2026-11-25)

### Rectangle presets

| Preset (`id`) | Detail | Font | Size | Times | Arrival | Most trains per line |
|---|---|---|---|---|---|---|
| Default (`default`) | Full times, compact | Standard | Compact | Full | no | as many as fit |
| Packed (`packed`) | Shortened times, as many trains as fit | Condensed | Compact | Shortened | no | as many as fit |
| Large (`large`) | Bigger text, fewer trains | Rounded | Regular | Shortened | no | 3 |
| Next train (`arrivals`) | The next train and when it arrives | Standard | Regular | Full | yes | 2 |
| Departure board (`board`) | Monospaced, columns line up | Monospaced | Compact | Shortened | no | as many as fit |
| Schedule (`timetable`) | Serif, like a printed schedule | Serif | Compact | Full | no | as many as fit |
| Soft (`soft`) | Rounded text, full times | Rounded | Compact | Full | no | as many as fit |
| Commuter (`commuter`) | When the next train arrives, then as many as fit | Condensed | Compact | Full | yes | as many as fit |
| Next two (`nexttwo`) | Big and rounded, only the next two trains | Rounded | Regular | Full | no | 2 |
| Terminal (`terminal`) | Big monospaced text, up to four trains | Monospaced | Regular | Shortened | no | 4 |
| Headline (`headline`) | Big serif text, up to three trains | Serif | Regular | Shortened | no | 3 |
| Three lines (`threelines`) | No station row, a third line of trains | Standard | Compact | Shortened | no | as many as fit |
| Countdown (`countdown`) | Minutes until each train on both lines: "33rd 4m, 14, 24" | Standard | Compact | Minutes, "h m" units | no | as many as fit |
| Ride time (`ridetime`) | The wait, then the ride to the last stop on the first train: "33rd 4m→22m, 14" | Standard | Compact | Minutes, "h m" units | ride time | as many as fit |
| My line (`myline`) | Only your first line, on one line, large | Rounded | Extra large | Shortened | no | 3 |
| Night owl (`nightowl`) | AM or PM after every time: "11:50 PM, 12:10 AM" | Standard | Compact | Full, AM and PM on every time | no | as many as fit |

Source: `WidgetPreset.builtIn`. Sixteen: the last four were added on 2026-12-02 from ideas the owner asked to see built, under working names until they pick (ids do not depend on the names). My line and Night owl brought two options with them, "Show only my first line" and "Show it after every time" (see Look settings). Three lines is the only one with From station off, added 2026-11-29 to use the room it leaves. Roomy was added and removed the same day; anyone on it is back on Default. (decided 2026-11-23; still waiting for the owner's approval of the set)

### Round presets

| Preset (`id`) | What the circle shows | Font |
|---|---|---|
| Minutes (`minutes`) | From station, "4 min", the line | Standard |
| Clock time (`clock`) | the line and when its next train leaves | Standard |
| Next two (`nexttwo`) | the station, "4, 14 min", the line | Rounded |
| Two lines (`twolines`) | two lines, each with the minutes until its next train; no room for From station | Condensed |
| Arrival (`arrival`) | always clock times: when the next train leaves, and under it when it reaches the end of its line ("9:20", "→9:42") | Standard |
| Big number (`bignumber`) | station off: the wait as large as it goes ("4 min"), the line under it | Standard |
| Badge (`badge`) | the line and its wait on one row: "33rd · 4m" | Standard |
| There by (`thereby`) | only when the next train reaches the end of its line: the line, then "→9:42". Always a clock time | Standard |
| Bare (`bare`) | Minutes with "Show the circle" off | Standard |

Source: `RoundPreset.builtIn`; the wording is worked out by `RoundFace.make`. Under a minute reads "Now"; an hour or more away reads "1h 5m". Badge, There by and Bare were added on 2026-12-02 (nine presets now). Badge and There by follow one train, so they have no trains stepper; Badge has room for one letter of unit and none for AM or PM; There by never counts minutes, since an arrival is a clock time. Every preset that counts minutes says so: Two lines reads "33rd 4m" and Big number "4 min" since 2026-11-30. Six presets since 2026-11-29: Wait and time was added and removed the same day, the Countdown ring was removed (a look saved on it reads as Minutes) and Arrival and Big number added. (built 2026-11-26. **The fonts are a default waiting for the owner's answer.**)

## Live or sample trains

`liveSwitch` in `WidgetView`, `AppModel.showsLiveData`, `SampleBoard`, `PreviewFeed` (decided 2026-12-02)

- **"Live", at the title's left**, opposite the Settings button: the word over a small switch (stacked since 2026-12-02), one control, so a tap on either flips it; VoiceOver reads "Show live data in the previews, On" or "Off". It is not a row in the settings and not part of any look.
- **Off, which is how it starts:** every preview draws `SampleBoard`: from Journal Square at 9:16 AM on a Monday, trains to 33rd Street in 4, 14, 24… minutes, to World Trade Center in 7, 17, 27… and to Newark in 9, 24, 39…, rides of 22, 12 and 14 minutes, no delay and no issue. A preset then always shows what it was made to show. The press-and-hold explanations draw from it too.
- **On:** every preview draws exactly what the widget would show on this phone right now if saved: your station, PATH's live times, open issues.
- **It changes only the in-app previews.** The widgets on the lock screen never read it: they always draw live data. The switch's explanation says so.
- **One constant.** Tests and screenshots use the same sample (`-sampleWidgetData YES` forces it whatever is stored), so a preview test never depends on what PATH is running.
- **The live previews keep time.** `PreviewFeed.tick` moves their clock on every 15 seconds while the tab is open and asks PATH again every two minutes. Until 2026-12-02 the clock stood still from the last refresh, so a preview opened as a train left kept saying "Now" for as long as the tab stayed open.
- **"Now" never hides other text** (`NowHidesNothingTests`). A train under a minute away reads "Now"; set to two trains, the circle reads "Now, 14m" (it said only "Now" until 2026-12-02, which is what the owner saw on Next two). The Rectangle and Inline already wrote "Now, 14 min, 24". The widgets and the previews share this code, so the fix is in both.
- Restore defaults turns Live off again.

## Look settings

Each group is a `FoldCard` that folds away and remembers it; folded, it shows its current value. Only the shape's own groups are here. What every shape shares (the lines, muted issues) is in the Settings sheet, and favorite stops are starred in the station list. (2026-11-27)

Rules for every shape (2026-11-30):

- **Radios and ticks never share a section.** The choice between clock times and minutes left is a section of its own, **Time Format** ("Times" until 2026-11-30); **Line Format** ("Show" until then) holds only ticks and the trains stepper.
- **A row starts with a verb** where it would otherwise be unclear: "Show clock times", "Show minutes left", "Show AM and PM", "Show last stop's arrival time", "Show units", "Show last stop's duration", "Show the station", "Skip the next train", "Compact text", "Show a third line of trains", "Show the issue mark". A row means the same on every shape that has it.
- **Options that depend on another slide in under it, set in** (`dependent()` in `WidgetView`), and slide away when it is turned off or another radio is chosen: the way Muted issues opens in Settings. A hidden option keeps what it was set to. Nothing is greyed out, except the trains stepper on the two Round presets that follow one train each.
- **Every row explains itself when pressed and held** (`infoPopover`). For a tick or a radio the explanation carries a small picture of the widget's text with the option off and on: what it adds is green, what it takes away is red and struck through (`TextDiff.merged`, `EffectPreview`). The picture is worked out from the look in hand when the popover opens. Fonts, sizes and the stepper have words only.
- **Each shape owns its settings.** Nothing set on the Rectangle changes Round or Inline unless Round is told to follow it (below). Before 2026-11-30 the only thing the three shared was which line came first, and the row for it read "First line shown: the first line of the rectangle widget", which looked as if more was shared.

**Time Format** (`timesCard`), on every shape. The option that is alike under each radio comes first and is named alike; what belongs to the last stop comes second (2026-11-30):

- **Show clock times** (the default except on the minute presets). Under it:
	- **Show AM and PM:** after the last time on the line, and before that after the last time on each side of noon or midnight: "7:16, 7:30, 7:50 PM", "11:50 PM, 12:10, 12:30 AM". Every time reads with the next AM or PM to its right. With an arrival: "7:10→7:33, 7:30 AM"; leaving and arriving on different sides, "11:50 AM→12:13, 12:10 PM" (`CompactTimes.string`). Off by default.
	- **Show last stop's arrival time** ("Show arrival time" until 2026-11-30): when the first train reaches its last stop, joined to the first time by an arrow and nothing after: "7:16→7:35, 7:30". Not on Round, where Arrival is a preset.
- **Show minutes left.** Under it:
	- **Show units** (on by default) and, under it while it is on, two radio rows: **hr min** and **h m** (`WaitUnits`, `WaitFormat`). The unit is written once for each kind of wait, on the first: "20 min, 50, 1 hr 20 min, 1 hr 50" or "20m, 50, 1h 20m, 1h 50" (`CompactTimes.minutes`). Off, every wait is bare minutes, an hour or more included: "20, 50, 80". Off is the tick itself, so there is no "Off" row under a tick that is on.
	- **Show last stop's duration** ("Show ride time to the last stop" until 2026-11-30; off by default): how long the first train takes from this station to its last stop, joined to the first wait by an arrow: "20m→23m, 50" (`BoardRow.ride`). It is the schedule's usual ride, not a live figure. Until 2026-11-30 it trailed the last wait after a dot.
	- A wait is counted from the timeline entry's own time, and the widget asks to be redrawn every minute. Under a minute is "Now".
- **Never a wait and a clock time together.** A train an hour or more away is hours and minutes, never a clock time.

Rectangle:

- **Font:** Standard, Rounded, Monospaced, Condensed, Serif (`WidgetFontStyle`). Sets the typeface of the whole widget.
- **Font style** (2026-12-02): **Bold stations** (on: the station in the top row and each line's name, as always) and **Bold times** (off: clock times and waits). Stored with the look (`WidgetStyle.boldStations`, `boldTimes`); a look saved before it existed reads as names bold, times not. Bold text is wider, so a line may hold one train fewer.
- **Size:** Compact ("Smaller text, more trains"), Regular ("Larger text, fewer trains") or Extra large ("The largest text, fewest trains"; called "Large" for a day on 2026-11-30, which clashed with the preset the owner calls Large). The text is never shrunk to fit: larger text simply shows fewer trains.
- **Time Format**, above.
- **Line Format:**
	- **Show up to N trains** (the stepper, 1 to 8, "Show as many trains as fit" at the top), counted on each line.
	- **Skip the next train:** each line starts from its second train, for a walk too long to catch the next one. A line down to its last train still shows it. Off by default.
	- **Compact text** ("Squeeze the text", and before that "Compress more"): the one switch for fitting as many trains as the line holds. Clock times drop the hour where it repeats ("9:20 :40 :50", which was the separate "Use compact times" row), waits lose their spaces ("20m,50,1h20m"), and the letters sit closer. It reads on when either half is set (`WidgetStyle.isCompact`), so a look saved with only shortened times draws as it did. Inline has the row too (`InlineLook.isCompact`); Round does not.
	- **Show the station** ("From station" until 2026-11-30): the top row ("From J Sq: 9:04 PM"). On by default. Turning it off raises the `hide-widget-header` guide first, because the last-updated time, the refresh tap and the alert mark are on that row and go with it. Off, two lines stand further apart (`lineSpacing`), and there is room for a third.
	- **Show a third line of trains:** one more line your station has trains to, after the usual two (`WidgetStyle.thirdLine`, `BoardRules.widgetTargets(…count:)`): Newark at Journal Square. Listed, set in under Show the station, only while the station is hidden and the size is smaller than Extra large. A station with no third line stays at two.
	- **Show only my first line** (2026-12-02, `WidgetStyle.onlyFirstLine`): one line instead of two, the first your station has a train to in the Lines preferred order (`Board.singleLine`). It stays on one row and keeps the cap from the stepper, where a station that only has one line fills both rows. While it is on, the third-line row is not offered. My line starts with it on.
- **Show it after every time** (2026-12-02, `WidgetStyle.periodOnEvery`), set in under Show AM and PM while that is on: "11:50 PM, 12:10 AM" instead of AM or PM once at the end. Night owl starts with it on.
- **Restore preset**, described above.

Round:

- **Font** and **Size**, each two radio rows (`sourceRows`): **Use the same as Rectangle** (it says what that is now) or **Choose your own**, with the choices under it. Following the Rectangle, the widget takes the font or size of the Rectangle's saved look when it draws (`RoundLook.resolved(rectangle:)`). Every preset starts on its own font at Regular, so nothing changed for a look saved before this. Size is new on Round: Compact, Regular or Large scale the text (`RoundLook.textScale`), and text that would run over the circle is still shrunk. (2026-11-30)
- **Font style:** the same two switches (`RoundLook.boldStations`, `boldTimes`). Off, names are medium; on, the time or wait is bold instead of semibold. They are Round's own, whatever the font follows.
- **Trains toward** ("Line" until 2026-11-30): **Follow Lines preferred** (the first line your station has, in the order set in Settings) or one end of a line by name. At a station those trains do not leave from, it follows Lines preferred. It is not part of the look and does not count as an edit to a preset, but like the look it waits for Save and is undone by Cancel (`AppModel.savedRoundLine`, `savedInlineLine`; it took effect at once until 2026-11-30).
- **Times.** Under clock times: **Show AM and PM** on every face but Two lines; it sits under the time when that row is free and small beside it otherwise (`RoundLook.canShowPeriod`; until 2026-11-30 only one large time with the station hidden had it). Under minutes: **Show units**, on for every preset including Big number, on every face that counts minutes (`hasUnit`); Two lines writes "33rd 4m" whatever the style, since there is room for one letter only. **Show ride time to the last stop** is listed for a single wait with the station hidden, where there is a row for it ("23m ride"). Arrival is always clock times, so its Times section holds only AM and PM.
	- "min" is never dropped to make room: with the station shown the line sits under the number and the unit moves beside it, small (`RoundFace.suffix`), and the text shrinks to fit. "JSQ, 5, 33rd" with no unit was the owner's complaint.
	- From an hour on a wait reads "1h 5m" in the circle whatever the unit style, since "1 hr 5 min" does not fit; with units off, "65".
- **Show:** **Show up to N trains** (1 or 2; `RoundLook.trains`: two is "4, 14 min", and what Next two starts on; Two lines and Arrival follow one train each, so there the stepper is greyed and says so); **Skip the next train**; **Show the station** (`RoundLook.showsFrom`: the station's short code small above the number, the line under it; Arrival writes "JSQ→33rd" on top; Two lines has no room and no such row; Big number starts with it off).
	- **Show the circle** (`RoundLook.showsCircle`, on by default; explored 2026-12-02, default and name awaiting the owner): off, the dim circle iOS draws behind the widget (`AccessoryWidgetBackground`) is left out, the text stands on the wallpaper and is drawn a tenth larger (`RoundLook.bareScale`). The folded section then says "no circle".
	- Minutes and Clock time are one layout, so each becomes the other when its Times choice is flipped, and reads "Edited".
	- **The large text always fits the circle:** its size steps down with its length and it then shrinks to the width it has (`minimumScaleFactor`).
- **Restore preset.**

Inline, called "One line" until 2026-11-29 (`InlineLook`, `InlinePreset`, `InlineFace`):

- **Font and size: set by iOS.** One row says so, and its explanation says why: iOS draws the line above the clock in its own font, size, weight and color, as it does the date. That is why station names are not bold there. Not checked against a real lock screen; Apple's documentation describes the family as one row of text and an optional image.
- **Trains toward:** as on Round, and its own setting (`inlineLine`). To is always the end of that line.
- **Times:** all three clock options (AM and PM added 2026-11-30) and both minute options. Minutes read "in 4, 24 min".
- **Show:** **Show up to N trains** (1 to 4); **Skip the next train**; **Show the station** ("JSQ → 33rd", on by default; off, the line starts with the line's name and there is room for one more train; no train symbol is ever drawn); **Show the issue mark** (on by default: a warning triangle leads the line and " · delays" ends it when the line has a long delay or a PATH issue; off, the usual ! follows the name).
- **Show two lines** (2026-12-02, `InlineLook.bothLines`): the next train of two lines in the one row, the line the widget follows first: "33rd 4m · WTC 7m", or "33rd 9:20 · WTC 9:23" on clock times (never one of each). When both do not fit, the line falls back to the followed line with as many trains as set (`InlineFace.leading` marks the two-line form, which is not a count of trains). At a station with one line it changes nothing. The Both lines preset starts with it on.
- **Presets:** Clock times ("JSQ → 33rd 9:20, 9:40"), Arrival ("JSQ → 33rd 9:20 → 9:42"), Minutes ("JSQ → 33rd in 4, 24 min"), Packed (station off, compact: "33rd 9:20 :40 :50 10:00"), Three trains (station off: "33rd 9:20, 9:40, 9:50").
- **Trains are dropped before text is cut:** the view offers the line with fewer and fewer trains (`InlineFace.candidates`) and iOS draws the first that fits (`ViewThatFits`).
- **Why a change can seem not to apply** (the owner's report on build 2, 2026-11-30). Every Inline edit is sent to the widget on Save and the timelines are reloaded; a test now walks each option through that (`everyInlineEditIsSentToTheWidgetOnSave`). Nothing on the Rectangle is read by the Inline widget. What does happen: the line has little room, so raising the trains past what fits changes nothing you can see, and the issue mark shows only while there is an issue. The trains stepper now says how many the preview has room for ("The line has room for 2 now"; `InlinePreviewCard.fittedTrains`), and the issue mark's explanation says it is usually invisible. Whether the real lock screen gives the line less room than the preview is still not checked.
- **The preview is close, not exact.** See [Inline room](#inline-room).
- **Restore preset.**

All of this but Trains toward is part of the look (`WidgetStyle`, `RoundLook`, `InlineLook`), so it is saved with the preset in hand. A look saved before an option existed still reads, with that option at its default.

### How a change is shown in the preview

A preview does not jump to the new look (`LookChange`, 2026-11-30; one set of timings for every shape, `PreviewMotion`, since 2026-12-02):

1. If the change takes text away, the old look stays for about 0.4 s with what is going in red.
2. The old drawing fades out as the new one fades in (0.3 s), with what the new one added in green.
3. After about 0.8 s the colors fade to the widget's own.

- **Only two things ever move** (2026-12-02, after the owner called the change to Compact text "bad"): a color arriving on or leaving words that stay where they are (`PreviewMotion.tint`), and one whole drawing fading into the next (`PreviewMotion.swap`, through `swapsOnChange`). Nothing slides and no line changes its width, its letter spacing or its number of trains in place: before, the text was swapped inside one view, so the line jumped to its new width while the old words were still fading.
- **A change that redraws the line has no red or green** (`PreviewLook.restyles`): font, size, Bold stations, Bold times, Compact text and Round's circle. Every word would light up and fight the change of shape, so those are the fade alone.

- What counts as changed is worked out word by word (`TextDiff.diff`: a time such as "9:20" or "7:16→7:35" is one word). The Rectangle colors words in its lines and the whole station row; Round colors the top, the number or the bottom (`RoundTint`); Inline colors words in its line.
- With Reduce Motion on, the new look is simply drawn.

## Inline room

`InlineRoom` (2026-12-02)

The real widget needs no measuring: it offers the line with fewer and fewer trains and iOS draws the first that fits. The in-app preview and its "The line has room for N now" note do, and they used a fixed 320-point line, which had room for two trains where the owner's phone showed three.

- **The rule, one for every phone:** the line's room is the screen's width less 28 points each side; the text is 22 points, regular; iOS keeps the short date in front with about 12 points after it.
- **What it rests on:** the owner's lock screen photo of 2026-11-29, from a 440-point-wide phone. Measured in it: the whole line 309 points long and centered, "Sun 29" 68 points wide, a 12-point gap. So a line of at least 309 points fits on 440; the 28-point margin (384 points of room) is an estimate that also makes room for the three trains seen.
- **The phone's text size changes nothing here.** The lock screen's date was not seen to follow it, and nothing documents that it does. `InlineRoom.fontSize(for:)` takes the text size and is the one place to change if it turns out to.
- **Not verified:** the true limit on any phone (a longer line may fit), other phone widths, and large text sizes.

## Legend

A grey banner under the carousel, above the settings, saying what each mark in the widget means: all of them at once, one under another (`LegendBanner`). Until 2026-11-30 it showed one mark per page with dots under it.

Each entry is a few words, with no bold-names entry (2026-11-30, on the owner's word that the explanations were too wordy):

- **Rectangle:** the refresh button ("Refreshes the times shown."); "33rd?" ("Short delay on this line.") and "33rd!" ("Long delay on this line.") as two entries; the warning triangle ("An issue elsewhere, or an unconfirmed holiday schedule."); the arrival arrow ("Arrival time at that line's last stop.").
- **Round:** Now; "33rd?" and "33rd!"; the station above the number; the small triangle on top.
- **Inline:** "JSQ → 33rd"; the arrival arrow; the warning and "delays"; the warning alone; why fewer trains may show than were set.
- **Four entries were taken out on 2026-12-02**, on the owner's word, counted in the Rectangle's order as it then stood (nine entries): the 1st "From J Sq: 9:04 PM", the 3rd "From J Sq: schedule", the 7th "33rd! Suspended" and the 8th "33rd ~9:20". The same marks left the other two shapes ("~4" and Suspended on Round; "in ~4 min" and Suspended on Inline). The marks themselves are still drawn; only their legend entries went.
- **The X closes the whole legend for good**, on every shape. "Widget legend" under About in Settings brings it back and returns to the Widget tab; so does Restore defaults.

## A line that is suspended or has no live trains

Proposed 2026-11-30, built so the owner can see it, awaiting confirmation.

- **Suspended** (`LineStatus.suspended`): an open, unmuted PATH issue of the suspension kind names the line (`BoardPlan.apply(issues:)`), and the live feed has no train for it. The Rectangle writes "33rd! Suspended" in place of the times, the circle writes "Suspended" where the number goes, and Inline writes "JSQ → 33rd Suspended". A live train on the line outweighs the alert: the trains show as usual (`BoardPlan.Group.status`).
- **No live trains** (`LineStatus.noLive`): inferred, so worded more softly. PATH's feed lists, for each station, only the destinations with a train coming; a line that is not running is simply missing from the answer, and nothing in the answer says "none". `LiveGap.isMissing` therefore asks for all of: the feed answered and lists a train at this station for another destination later than this line's first scheduled train plus five minutes (so this line's train would have been listed before it); the schedule has two or more of this line's trains due in the next twenty minutes; and none of them is listed. `LiveGap.confirm` shows it only once that has held for four minutes (`LiveGapLog`, `livegaps.json` in the App Group). Then the line keeps the schedule's times with "~" in front: "33rd ~9:20, 9:40", "~4" in the circle.
- The Trains tab puts a strip over the line's list ("Suspended" in red, "No live trains" in orange, `TrainsView.statusBanner`) and greys the scheduled rows.

## The widgets themselves

Three entries in the widget gallery, in one bundle (`PathGlanceWidgets`):

- **"Next PATH trains"** (`PathBoard`): `accessoryRectangular` (lock screen). The home screen's medium size was offered until 2026-11-30 and never designed, so it is gone. One timeline entry per departure, so times drop off on their own. The refresh button reloads it; iOS ignores widget buttons while the phone is locked. Each line links to that line's list in the app (`AppLink`).
- **"Next PATH train"** (`PathRound`): `accessoryCircular`. It counts minutes, so its timeline has an entry for every whole minute (see "Read late" below). Tapping it opens its line's list in the app. It is a second widget and not a third family of the first, so each keeps its own timeline.

- **"PATH trains inline"** (`PathInline`): `accessoryInline`. An entry per departure, or per minute when it counts minutes. Tapping it opens its line's list in the app.

All three read the same station, live times and issues (`WidgetPlanner.plan` in `Shared/`, moved out of the widget target on 2026-11-30 so it is tested; the widget only adds its own location fix).

### One look at PATH, shared

iOS rebuilds the three widgets at the same moment. They share one look at PATH's two feeds (`SharedFeed.look`): the first asks, the others wait for its answer, and the answer is kept in the App Group (`feed.json`) for two minutes so a widget rebuilt a moment later, or the app, reads it too. A failed look is kept as well, so it is not retried at once. Only the widget that made the look writes what it taught (which schedule today runs, the issue log); the others read. The app's Trains tab and Widget tab use the same look, at most 20 seconds old.

Each widget asks to be rebuilt every 30 minutes with live times on, every hour without. Apple grants each widget roughly 40 to 70 rebuilds a day, and the 20 minutes asked for before 2026-11-30 was 72. (`WidgetTimeline.reloadDate`)

### Read late

iOS often rebuilds a widget late, so a timeline has to stay true long after it was made (`WidgetTimeline.moments`):

- **The first two hours** have an entry for every change: every train's leaving, and every whole minute for a widget counting minutes. Before 2026-11-30 a minute timeline stopped after 30 minutes and its last count stayed on the lock screen.
- **The next two hours** are marked stale: every shape writes clock times, which do not go wrong by being read late, and the Rectangle's top row says "schedule".
- **The last entry** says "Open PathGlance to refresh" ("Open PathGlance" above the clock, "Open app" in the circle).
- A count drawn more than 45 minutes after the timeline was made carries the schedule-only mark, since a rebuild was due and has not come.

### When live times cannot be read

The Rectangle's top row shows when PATH's live feed last answered, not when the widget was drawn. If it has not answered in 30 minutes the row says "From J Sq: schedule". Round and Inline have no such row, so a wait worked out from the schedule alone has "~" before it: "~4", "in ~4, 24 min". Clock times get no mark; they are what the schedule says. With live times switched off nothing is marked. (`Board.isEstimate`, `SharedFeed.Look.liveMissing`; built 2026-11-30. **The mark and the word are a first choice, not yet seen by the owner or on a lock screen.**)

Before the app has ever downloaded a schedule, the Rectangle says "Open PathGlance to download the schedule", the line above the clock "Open PathGlance" and the circle "Open app".

## Settings sheet

Opened by the menu button (`SettingsSheet`). Groups, top to bottom:

- **Preferences** (was "Station"):
	- **From \<station\>**, with where it comes from and what the phone last found nearest on the line under it. Opens the station list.
	- **Location access**, with its state under it. A tap asks for the next step up: While Using, then Always. iOS asks each of those once, so after that, and when access is off, the tap opens the Settings app. With Always it reads "Always allowed" and does nothing.
	- **Muted issues**, with the muted kinds under it. A tap opens the checks in place. (moved from the Widget tab 2026-11-27) Ticking one asks first with the same guide as an issue's own sheet (`AppModel.toggleMute`; it muted without asking until 2026-11-30).
- **Lines preferred** (was "Lines shown" on the Widget tab): a row per line with a round check, then a drag handle at the end of the row (`LinesPreferredRows`; the handle led the row until 2026-11-30). Starts folded. Dragging sets the order of the Trains tabs, the rectangle widget's rows and the round widget's first line; the check hides a line from all three and raises `hide-line`. It is one list in `AppModel` (`lineOrder`, `hiddenTargets`), stored in the App Group so the widgets read the same one. The order never adds a line to a widget: it only arranges the lines the station's rules give it. The standard order leaves every station exactly as it was. (2026-11-27)
- **Schedule:** "Last updated" and "Schedule" (the schedule's name), and "Update schedule now". When more than one different schedule has been downloaded, they are listed below as **Earlier schedules** with the days each was in use; one alone is just the one already named. (2026-11-27)
	- One schedule is listed once. Builds 1 and 2 could file the same schedule again at every download, because PATH's page was read in no fixed order and the fingerprint followed that order. The trains are now put in one order before they are saved or fingerprinted (`Departure.inScheduleOrder`, `TimetableArchive.fingerprint`), and entries that hold the same trains are folded into one when Settings opens (`TimetableArchive.removeDuplicates`). (2026-11-30)
	- In a debug build a row opens in place to show what the schedule holds: per day type, each line's first and last train, how many run and the most in one hour (`ScheduleContentView`, `ScheduleSummary`).
- **Text size:** the app follows the phone's text size. Zero, "Phone size", is exactly that size; the slider moves it up to three steps either way from there, and "Back to phone size" returns to it (`AppModel.textSize(system:offset:)`). It stops at the smallest and largest sizes the layouts are made for. The widgets have their own Size. (2026-11-27; zero was one step above the phone's size until 2026-11-29, so the app now draws one step smaller than the screens that were approved)
- **Learned day types:** which schedule PATH really ran on each day, worked out by the widget from live arrivals. Hidden until there is at least one day in it. (2026-11-27) A day opens in place to show how far the live trains were from each schedule and, when it ran another schedule than the calendar gives it, how that one differs line by line: trains, first and last, most in an hour (`DayTypeText`, `ScheduleSummary.difference`). (2026-11-30)
- **Support the app:** Buy Me a Coffee, PayPal, Venmo, Cash App. Each opens outside the app; nothing is locked behind a tip. (decided 2026-11-23) The section shows in debug and TestFlight copies only (`AppInfo.showsSupport`, `AppInfo.distribution`): the App Store copy leaves the links to the website, since links to outside payment are only allowed on some storefronts. A TestFlight copy is told by its receipt being named "sandboxReceipt"; that check is unit-tested and not yet seen on a TestFlight build. (2026-11-30)
- **About:** Email the developer, Report a problem, Share, Help, Privacy policy, Welcome note, Widget legend, then one block of text with the version, the developer and the not-affiliated disclaimer (`AppInfo`).
- **Restore defaults:** always asks (`restore-defaults` guide, cannot be silenced), with three boxes for what to keep: "Keep favorite stops, line order and hidden lines", muted issues, lock screen presets. All start unticked each time. (2026-11-27; line order joined the first box 2026-11-29)

The sheet has no subtitle under its title, and no row that is only text: what a row is set to sits on a second line under its title (`DetailRow`). (2026-11-27)

## Open questions

- **Round presets' fonts and pairings** with the rectangle presets, as drawn on the design page's Review tab.
- **Arrival with From station on** writes "JSQ→33rd" on top, where the design page drew only "JSQ": the circle would otherwise not say which line it is.
- **Inline on a real lock screen:** how many characters fit, whether iOS keeps a short date in front, and how the symbol sits have not been seen on a phone.
- **Minutes on a real lock screen:** iOS decides how often a widget is really redrawn; the rectangle counting minutes has only been seen in the app's preview.
- **"Compress more"** is read as closer letters and no space after commas.
- **More toggles suggested, not built:** see [`ideas.md`](../ideas.md).
- **The twelve rectangle presets**, the six round and the five inline ones still wait for approval.
- **Not seen on a real lock screen:** the round and inline widgets, three lines and the Large size have only been drawn in the app's preview.
