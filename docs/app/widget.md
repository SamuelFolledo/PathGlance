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

"Rectangle", "Round" and "Inline" as `UnderlineTabs`, the same tabs as the lines on Trains. The three shapes are pages side by side: tap a tab, or swipe anywhere under the preset strip, and the page slides across. A swipe on the strip moves the strip instead. (decided 2026-11-26)

## Preview and presets

The preview is a strip of the shape's presets, each drawn **at the size and spacing it has on the lock screen** (`Carousel` laid out by `StripMetrics`, see [UI](../shared/ui.md); the owner, 2026-12-03, replacing the one enlarged card in the middle of 2026-11-26). The preset's name is under each card and dots are under the row. It replaces the "Presets" row and its sheet.

- **Measured from the owner's lock screen photo** (2026-12-02, a 440-point-wide phone with two Rectangle widgets side by side): the first widget's text starts 43.7 points in and the second's 196 points after it. With the widget 172 points wide that is **36 points clear at each side and 24 between the two**. Other phones keep the margin's share of the width (36/440) and the widgets their real size (160 × 72 and 72 below 430 points wide), so the gap is what is left. **The 172 is iOS's documented size, not read off the photo: the photo's text block is 155 points wide, so either iOS insets the widget's content about 8 points a side or the widget is narrower than the preview draws it. Not settled.**
- **Rectangle: two cards whole on screen**, side by side as in the photo, and only a sliver of the next (12 points on the owner's phone) at the edge. Text is never shrunk.
- **Nothing is drawn behind a preview** (the owner, 2026-12-03, later the same day): the navy card every preview stood on is gone from all three shapes, because the lock screen has no such thing and it misled. The text stands straight on the strip in the app's own text color; the chosen item is marked only by its outline or ring and its tinted name.
- **The room at the two sides is equal**, wherever the strip rests: the first whole card is as far from the left edge as the last whole card is from the right, so the same amount of a neighbour shows at each side (`StripMetrics.sideMargin`; with the first preset chosen nothing is there to peek in at the left, and the room stays).
- **Round: four circles whole on screen**, in the band the two rectangles fill. Each is only the dim circle iOS draws, a plain grey (0.35), with no card behind it. The chosen one has a ring a little outside it.
- **Inline: one line, centered,** as wide as the line above the clock (`InlineRoom`), plain text with nothing behind it and no clock under it. The date and the text are centered together as one line, as iOS does (the text was held to the left of its room until 2026-12-03). It has no outline: the one line on screen is the chosen one, and its name is in the tint color.
- **The first preset leads**, so at the start nothing peeks in from the left.
- **Tap a card to choose it.** A card that only peeks in is brought whole on screen. **Swiping scrolls** and snaps to cards, and does not by itself change the choice: only when the chosen card has left the screen does the choice move, to the leftmost card still whole on screen if it left at the left and the rightmost whole one (not the one peeking in) if it left at the right (`StripMetrics.chosen`), once the strip has come to rest.
- **The chosen card** has its outline and its name in the tint color. A card that only peeks in is fainter as a whole (0.4, `StripMetrics.opacity`).
- **A Round look with "Show a background" off** keeps a trace of its circle in the preview (0.15 against 0.35, `StripMetrics.circleOpacity`), never none, so the eye still sees where the widget ends; its text is at full strength.
- Backdrops never take a tap (`allowsHitTesting(false)`): an earlier backdrop under the strip swallowed taps meant for the cards.

- **Each card is the widget itself**, drawn by the widget's own view at its real size, not enlarged (it was enlarged 1.6 times until 2026-12-03). All cards read one `PreviewFeed`. What they draw from is the [Live switch](#live-or-sample-trains)'s choice: sample trains, or this phone's trains now.
- **Nothing is drawn past the widget's frame:** each card clips to it, as the lock screen does. `RectangleFitTests` measures every Rectangle preset, and every font at every size with the options that add height, against both widget sizes (160 × 72 and 172 × 76). The owner saw the Large preset's text run past its card on 2026-12-02; no look measured taller than its widget, so that was not reproduced.
- **The chosen rectangle card behaves like the widget:** the top row refreshes, a line opens that destination's trains. Neighbours are pictures.
	- **Every card is drawn the same way; only the chosen one takes touches** (`WidgetPreviewCard`, 2026-12-03). The owner saw the first row jump up and down when a swipe along the strip handed the choice to another card. It was the newly chosen card's top row: chosen, it was a button, and not chosen, bare text, so changing the choice took the row out and put it back, and it slid as any row that comes or goes does. Seen in a recording of the simulator before the fix and gone after it. The settings under the strip were not moving: `testSwipingThePresetStripDoesNotMoveTheSettings` holds that, and the strip's height, for Rectangle and Round. Round and Inline cards never differed between chosen and not.
- **Edits stay with their preset.** An option changed while a preset is in the middle changes that preset: the card stays where it is and its name gains "· Edited". Save sends it to the widget and keeps it with the preset (`PresetBook.edits`, by preset id, one book per shape). A preset back at its built-in values has no entry. (decided 2026-11-27, replacing the Custom card of 2026-11-26)
- **Turning to another preset drops what was not saved** on the one left behind, with no question asked. Edits that were saved wait with their preset and show again when it is turned back to.
- **Restore preset**, the last row under each shape's settings, puts the preset in hand back to its built-in values. It is an edit like any other: the preview shows it at once, Save sends it, Cancel undoes it. It is greyed out when the preset has nothing to restore.
- **Taking over from older builds** (`PresetBook.resolve`): a saved look that matches no preset becomes edits on the first preset of its shape (Default, Minutes). The spare custom look those builds kept does too, unless the first preset is the one in use as built: what the widget shows is kept. The old keys (`customWidgetPreset`, `customRoundPreset`) are read once and removed.
- **Pinned:** the strip stays under the tabs while the settings scroll beneath it, over one fade with the header, which ends 14 points under the strip's dots (see [Glass headers](../shared/ui.md#glass-headers)); a phone on its side has too little height for that, so there it scrolls with the rest. (decided 2026-11-23)
- **Station names are heavier than times:** the station in the top row ("From **J Sq**") and each line's destination ("**33rd**") are bold; the times stay medium (`WidgetFontStyle.nameWeight`, `BoardLine.nameLength`). It applies to both widgets, the previews and every preset. The lock screen keeps weights but not colours, which is why this is done with weight. (decided 2026-11-25)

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
| Three lines (`threelines`) | No station row, Number of lines 3 | Standard | Compact | Shortened | no | as many as fit |
| Countdown (`countdown`) | Minutes until each train on both lines: "33rd 4m, 14, 24" | Standard | Compact | Minutes, "h m" units | no | as many as fit |
| Ride time (`ridetime`) | The wait, then the ride to the last stop on the first train: "33rd 4m→22m, 14" | Standard | Compact | Minutes, "h m" units | ride time | as many as fit |
| My line (`myline`) | One line on one row, large: Number of lines 1, Fill the room off | Rounded | Extra large | Shortened | no | 3 |
| Night owl (`nightowl`) | AM or PM after every time: "11:50 PM, 12:10 AM" | Standard | Compact | Full, AM and PM on every time | no | as many as fit |

Source: `WidgetPreset.builtIn`. Sixteen: the last four were added on 2026-12-02 from ideas the owner asked to see built, under working names until they pick (ids do not depend on the names). My line and Night owl brought two options with them: one line alone (now Number of lines to show at 1, with Fill the room off) and "Show AM and PM after every time" (see Look settings). The preset definitions were moved to the new fields on 2026-12-02 with nothing changed in what they draw; `PresetTableTests` pins every field of every preset and what each reads on the sample trains. Three lines is the only one with From station off, added 2026-11-29 to use the room it leaves. Roomy was added and removed the same day; anyone on it is back on Default. (decided 2026-11-23; still waiting for the owner's approval of the set)

### Round presets

| Preset (`id`) | What the circle shows | Font |
|---|---|---|
| Minutes (`minutes`) | From station, "4 min", the line | Standard |
| Clock time (`clock`) | the line and when its next train leaves | Standard |
| Next two (`nexttwo`) | the station, "4, 14 min", the line | Rounded |
| Two lines (`twolines`) | two lines, each with the minutes until its next train; the station is off as built and, turned on, sits small above both | Condensed |
| Arrival (`arrival`) | always clock times: when the next train leaves, and under it when it reaches the end of its line ("9:20", "→9:42") | Standard |
| Big number (`bignumber`) | station off: the wait as large as it goes ("4 min"), the line under it | Standard |
| Bare (`bare`) | Minutes with "Show a background" off | Standard |

Source: `RoundPreset.builtIn`; the wording is worked out by `RoundFace.make`. Under a minute reads "Now"; an hour or more away reads "1h 5m". Seven presets. Badge, There by and Bare were added on 2026-12-02, and Badge and There by removed again that evening on the owner's word: a phone left on either opens on Minutes (`PresetBook.resolve`), and a look saved with either face reads as Minutes (`RoundContent.init(from:)`), so nothing stored can stop the app or the widget. Every preset that counts minutes says so: Two lines reads "33rd 4m" and Big number "4 min" since 2026-11-30. Six presets since 2026-11-29: Wait and time was added and removed the same day, the Countdown ring was removed (a look saved on it reads as Minutes) and Arrival and Big number added. (built 2026-11-26. **The fonts are a default waiting for the owner's answer.**)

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

### Sections and their order

One order on every shape (decided 2026-12-02):

| Section (`FoldCard` id) | Rectangle | Round | Inline |
|---|---|---|---|
| **Font** | `widget-font` | `round-font` | `inline-font`, "Set by iOS" |
| **Font Style** | `widget-fontstyle` | `round-fontstyle` | none |
| **Font Size** | `widget-size` | `round-size` | none |
| **Time Format** | `widget-times` | `round-times` | `inline-times` |
| **Train Format** | `widget-trains` | `round-trains` | `inline-trains` |
| **Line Format** | `widget-show` | `round-show` | `inline-show` |
| **Layout** | `widget-layout` | `round-layout` | `inline-layout` |

- **The owner's ordering rule:** sections and rows the types share come first and in the same order; ones only some types have come after. Inside a section, the rows every type has come first, in the same order, and a row only one type has comes last.
- "Font Size" was "Size" and "Font Style" was "Font style" until 2026-12-02. Train Format, Line Format and Layout are what "Line Format" was, split in three. A section that survived kept its id, so what a person had folded stays folded; Train Format and Layout are new ids and start open.
- **"Trains toward" is gone as a section** (2026-12-02). Its rows are the last rows of Line Format on Round and Inline. It stays off the Rectangle, which shows the lines your station has in the order set under Lines preferred in Settings.

Rules for every shape (2026-11-30):

- **Radios and ticks never share a section**, unless the ticks are children that slide in under the radio that owns them, as in Time Format. Line Format on Round and Inline holds a stepper and radios; Train Format and Layout hold a stepper and ticks.
- **A row starts with a verb** where it would otherwise be unclear: "Show clock times", "Bold the stations", "Use compact text", "Fill the room with more trains". The two steppers are named for what they count: "Number of trains to show", "Number of lines to show". A row means the same on every shape that has it.
- **Options that depend on another slide in under it, set in** (`dependent()` in `WidgetView`), and slide away when it is turned off or another radio is chosen: the way Muted issues opens in Settings. A hidden option keeps what it was set to. Nothing is greyed out, except the trains stepper on the two Round presets that follow one train each.
- **Every row explains itself when pressed and held** (`infoPopover`). For a tick or a radio the explanation carries a small picture of the widget's text with the option off and on: what it adds is green, what it takes away is red and struck through (`TextDiff.merged`, `EffectPreview`). The picture is worked out from the look in hand when the popover opens. Fonts, sizes and the trains stepper have words only; the lines steppers show one line against the most.
- **Each shape owns its settings.** Nothing set on the Rectangle changes Round or Inline unless Round is told to follow it (below).

### Font, Font Style, Font Size

- **Font** (Rectangle, Round): Standard, Rounded, Monospaced, Condensed, Serif (`WidgetFontStyle`). Sets the typeface of the whole widget.
- **Font Style** (Rectangle, Round; 2026-12-02): **Bold the stations** (on: the station in the top row and each line's name, as always) and **Bold the times** (off: clock times and waits). Stored with the look (`WidgetStyle.boldStations`, `boldTimes`; `RoundLook` has its own). Bold text is wider, so a line may hold one train fewer. On Round, off, names are medium; on, the time or wait is bold instead of semibold.
- **Font Size** (Rectangle, Round): Compact ("Smaller text, more trains"), Regular ("Larger text, fewer trains") or Extra large ("The largest text, fewest trains"). On the Rectangle the text is never shrunk to fit: larger text simply shows fewer trains.
- **Round's Font and Font Size are each two radio rows** (`sourceRows`): **Use the same as Rectangle** (it says what that is now) or **Choose your own**, with the choices under it. Following the Rectangle, the widget takes the font or size of the Rectangle's saved look when it draws (`RoundLook.resolved(rectangle:)`). Compact, Regular and Extra large scale the circle's text (`RoundLook.textScale`), and text that would run over the circle is still shrunk. (2026-11-30)
- **Inline: one row, "iOS sets the font and size of this widget".** iOS draws the line above the clock in its own font, size, weight and color, as it does the date. That is why station names are not bold there. The section is titled Font and reads "Set by iOS".

### Time Format

`timesCard`, on every shape. The option that is alike under each radio comes first and is named alike; what belongs to the last stop comes second (2026-11-30):

- **Show clock times** (the default except on the minute presets). Under it:
	- **Show AM and PM:** after the last time on the line, and before that after the last time on each side of noon or midnight: "7:16, 7:30, 7:50 PM", "11:50 PM, 12:10, 12:30 AM". Every time reads with the next AM or PM to its right. With an arrival: "7:10→7:33, 7:30 AM"; leaving and arriving on different sides, "11:50 AM→12:13, 12:10 PM" (`CompactTimes.string`). Off by default. On Round it is on every face but Two lines, under the time when that row is free and small beside it otherwise (`RoundLook.canShowPeriod`).
	- **Show AM and PM after every time** (Rectangle only; 2026-12-02, `WidgetStyle.periodOnEvery`; "Show it after every time" until that evening), set in under Show AM and PM while that is on: "11:50 PM, 12:10 AM" instead of AM or PM once at the end. Night owl starts with it on.
	- **Show the arrival at the last stop** (Rectangle, Inline; "Show last stop's arrival time" until 2026-12-02): when the first train reaches its last stop, joined to the first time by an arrow and nothing after: "7:16→7:35, 7:30". Not on Round, where Arrival is a preset.
- **Show minutes left.** Under it:
	- **Show min and hr** ("Show units" until 2026-12-02; on by default) and, under it while it is on, two radio rows: **hr min** and **h m** (`WaitUnits`, `WaitFormat`). The unit is written once for each kind of wait, on the first: "20 min, 50, 1 hr 20 min, 1 hr 50" or "20m, 50, 1h 20m, 1h 50" (`CompactTimes.minutes`). Off, every wait is bare minutes, an hour or more included: "20, 50, 80". Off is the tick itself, so there is no "Off" row under a tick that is on. Round's Two lines writes "33rd 4m" whatever the style, since there is room for one letter only.
	- **Show the ride to the last stop** ("Show last stop's duration" until 2026-12-02; off by default): how long the first train takes from this station to its last stop, joined to the first wait by an arrow: "20m→23m, 50" (`BoardRow.ride`). It is the schedule's usual ride, not a live figure. On Round it is listed for a single wait with the station hidden, where there is a row for it.
	- A wait is counted from the timeline entry's own time, and the widget asks to be redrawn every minute. Under a minute is "Now".
- **Never a wait and a clock time together.** A train an hour or more away is hours and minutes, never a clock time. Round's Arrival is always clock times, so its Time Format holds only AM and PM.
- On Round, "min" is never dropped to make room: with the station shown the line sits under the number and the unit moves beside it, small (`RoundFace.suffix`), and the text shrinks to fit. From an hour on a wait reads "1h 5m" in the circle whatever the unit style; with units off, "65".

### Train Format

- **Number of trains to show** (the stepper, first on every shape; "Show up to N trains" until 2026-12-02). The row is laid out as the system's own Settings lays out a stepper row (`countRow`; the owner, 2026-12-03): the name at the left with a note under it in grey (the shape's limit), then what it is set to in the primary color with even-width digits, then the system's stepper, untinted. Nothing in the row is blue; until then the value stood under the name in the brand color. Room is held for the widest thing the stepper can say (`WidgetView.countValues`), and "As many as fit" stands on two lines (`WidgetView.stacked`), so neither the row's height nor the stepper's place changes with the value; on the Rectangle the name wraps to two lines for it. `testACountRowKeepsItsShapeWhateverItsValue` checks both and keeps the pictures (`99a-` to `99d-`).
	- **Rectangle: 1 to 8**, counted on each line (`WidgetStyle.maxTimes`). **8, the most, means as many as fit**, and the row then reads "As many as fit". Fewer show when fewer fit; the text is never shrunk.
	- **Round: 1 or 2** (`RoundLook.trains`: two is "4m, 14", and what Next two starts on). Two lines and Arrival follow one train each, so there the stepper is greyed and says so.
	- **Inline: 1 to 4** (`InlineLook.maxTrains`). The note says how many the preview has room for when that is fewer ("The line has room for 2 now"; `InlinePreviewCard.fittedTrains`).
- **Skip the next train** (every shape): each line starts from its second train, for a walk too long to catch the next one. A line down to its last train still shows it. Off by default.
- **Use compact text** (Rectangle, Inline; "Compact text" until 2026-12-02, and before that "Squeeze the text"): the one switch for fitting as many trains as the line holds. Clock times drop the hour where it repeats ("9:20 :40 :50"), waits lose their spaces ("20m,50,1h20m"), and on the Rectangle the letters sit closer. It reads on when either half is set (`WidgetStyle.isCompact`, `InlineLook.isCompact`), so a look saved with only shortened times draws as it did.

### Line Format

- **Number of lines to show** (the stepper, first; 2026-12-02).
	- **Rectangle: 1 to 3** (`WidgetStyle.lines`, drawn as `lineCount`). It replaces two ticks, "Show only my first line" and "Show a third line of trains". Each line is one your station has trains to, in the order under Lines preferred; a station with fewer lines shows the ones it has.
		- **3 is offered only while the station row is hidden and the size is below Extra large** (`hasRoomForThree`), the rule the third line always had: it needs the room of the station row.
		- **A 3 is remembered.** Show the station again while on 3 and the widget draws 2, the stepper reads 2, and the stored 3 stays; hide the station and the third line is back. The row's note says so while a 3 is waiting (`WidgetView.linesNote`).
		- A look saved with the older ticks reads as 1 ("only my first line"), 3 ("a third line") or 2 (`WidgetStyle.init(from:)`, `SharedStore.widgetStyle`); the old keys are read once and not written again.
	- **Fill the room with more trains** (Rectangle; `WidgetStyle.fillsRoom`, on by default), a tick that slides in under the stepper while it is 1.
		- **On:** the one line carries on over the rows the other lines would have had, without repeating its name: "33rd 9:20, 9:40, 9:50" then "10:00, 10:10, 10:20", and a third row too when the station row is hidden (`Board.fillRows`). It names up to the Number of trains to show over all its rows (`Board.fillCap`), which is why that stepper goes to 8; at 8 every row holds as many as fit.
		- **Off:** the line stays on one row and keeps the cap, as "Show only my first line" did (`Board.singleLine`). My line starts this way, at Extra large.
		- **The text is the size chosen under Font Size either way.** Nothing grows the text by itself when the line is alone: "larger" is a choice of Font Size, which the tick's explanation says.
		- A look saved with "Show only my first line" reads with the tick off, so it draws as it did.
		- A station that only has one line is not affected: with two lines asked for it still runs on over both rows with as many as fit.
	- **Inline: 1 or 2** (`InlineLook.lines`; a tick, "Show two lines", until 2026-12-02). Two is the next train of two lines in the one row, the line the widget follows first: "33rd 4m · WTC 7m", or "33rd 9:20 · WTC 9:23" on clock times (never one of each). When both do not fit, the line falls back to the followed line with as many trains as set (`InlineFace.leading` marks the two-line form, which is not a count of trains). At a station with one line it changes nothing. The Two lines preset starts on 2.
	- **Round: no count.** The circle follows one line, and the Two lines preset is the one face with two.
- **Which line** (Round, Inline; the "Trains toward" section until 2026-12-02): radio rows, **Use my first preferred line** ("Follow Lines preferred" until then: the first line your station has, in the order set in Settings) or one end of a line by name. At a station those trains do not leave from, it uses the first preferred line. Round and Inline each have their own (`roundLine`, `inlineLine`). It is not part of the look and does not count as an edit to a preset, but like the look it waits for Save and is undone by Cancel (`AppModel.savedRoundLine`, `savedInlineLine`). To, on Inline, is always the end of that line.

### Layout

- **Show the station from** (every shape; "Show the station" until 2026-12-02).
	- **Rectangle** (`WidgetStyle.showsHeader`): the [top row](#the-top-row). On by default. Turning it off raises the `hide-widget-header` guide first, because the last-updated time and the refresh tap are on that row and go with it. Off, two lines stand further apart (`lineSpacing`), Number of lines to show goes up to 3, and a warning sign about the station moves to the first line.
	- **Round** (`RoundLook.showsFrom`): the station's short code small above the number, the line under it; Arrival writes "JSQ→33rd" on top; Two lines has no room and no such row; Big number starts with it off.
	- **Inline** (`InlineLook.showsFrom`): "JSQ → 33rd", on by default; off, the line starts with the line's name and there is room for one more train.
- **Show a warning sign** (Inline; `InlineLook.showsIssueMark`, on by default; "Show the issue mark" until 2026-12-02): the [warning sign](#the-warning-sign) leads the line while there is something to warn of. Off, the line never carries a sign. Its explanation says it is usually invisible.
- **Show a background** (Round; `RoundLook.showsCircle`, on by default; "Show the circle" until the owner named it on 2026-12-02): off, the dim circle iOS draws behind the widget (`AccessoryWidgetBackground`) is left out and the text stands on the wallpaper **at the same size** (`RoundLook.fontSize`; it was drawn a tenth larger until the owner said no on 2026-12-03). The folded section then says "no background".
- **Show the station from is offered on every Round preset** (the owner, 2026-12-03; Two lines had no row until then). Two lines sets the station small above its two rows, which give up two points of size for it; Big number puts it on top with the line under the number, as Minutes does. Every row still shrinks to the circle before it is cut. No face is left without the row.

### Notes on each shape

- **Restore preset** is the last row under every shape's sections, described above.
- **Round:** Minutes and Clock time are one layout, so each becomes the other when its Time Format choice is flipped, and reads "Edited". The large text always fits the circle: its size steps down with its length and it then shrinks to the width it has (`minimumScaleFactor`).
- **Inline** was called "One line" until 2026-11-29 (`InlineLook`, `InlinePreset`, `InlineFace`).
	- **Presets:** Clock times ("JSQ → 33rd 9:20, 9:40"), Arrival ("JSQ → 33rd 9:20 → 9:42"), Minutes ("JSQ → 33rd in 4, 24 min"), Packed (station off, compact: "33rd 9:20 :40 :50 10:00"), Three trains (station off: "33rd 9:20, 9:40, 9:50"), Two lines ("33rd 4m · WTC 7m"; called "Both lines" until 2026-12-02, id `bothlines` unchanged).
	- **Trains are dropped before text is cut:** the view offers the line with fewer and fewer trains (`InlineFace.candidates`) and iOS draws the first that fits (`ViewThatFits`).
	- **Why a change can seem not to apply** (the owner's report on build 2, 2026-11-30). Every Inline edit is sent to the widget on Save and the timelines are reloaded; a test walks each option through that (`everyInlineEditIsSentToTheWidgetOnSave`). Nothing on the Rectangle is read by the Inline widget. What does happen: the line has little room, so raising the trains past what fits changes nothing you can see, and the warning sign shows only while there is an issue. Whether the real lock screen gives the line less room than the preview is still not checked.
	- **The preview is close, not exact.** See [Inline room](#inline-room).

All of this but the choice of line is part of the look (`WidgetStyle`, `RoundLook`, `InlineLook`), so it is saved with the preset in hand. A look saved before an option existed still reads, with that option at its default (`LookMigrationTests`).

### How a change is shown in the preview

A preview does not jump to the new look (`LookChange`, 2026-11-30; one set of timings for every shape, `PreviewMotion`, since 2026-12-02; quicker and with rows that slide since 2026-12-03):

1. If the change takes text away, the old look stays for about 0.4 s with what is going in red.
2. The new look arrives in 0.25 s (`PreviewMotion.duration`), with what it added in green.
3. After about 0.8 s the colors fade to the widget's own.

- **Rows slide, the rest fades** (the owner, 2026-12-03). A row that comes or goes is animated in place: the Rectangle's station row slides in from the top and its lines move down, a second or third line makes the block grow, and the Round's station slides in over the number. Any other change (`PreviewLook.styleKey` differs) is one whole drawing fading into the next (`swapsOnChange`): every change of typeface, size or weight, Use compact text, and on the Rectangle and Inline every change of words.
- **Words do not slide along a line** on the Rectangle or Inline, though the owner asked for it: AM and PM, min and hr, the arrival and the ride time fade as before. It was built with `contentTransition(.interpolate)` on 2026-12-03 and taken back the same day. A line is the first of several candidates that fits (`ViewThatFits`), and when a change picks another candidate the two were drawn over each other half way, cut off at the card's edge. The Round's number does change in place (`numericText`).
- **In the settings** every row that a change adds or removes slides in or out under the row it depends on and the rows below move to make room (on the whole list of a shape's options, so it does not depend on which control made the change). One row takes 0.25 s (`Theme.Motion.row`); a control that moves several asks for longer, and a preset, Cancel or Restore preset takes 0.5 s (see [Motion](../shared/ui.md#motion); since 2026-12-03, before that everything took 0.25 s). Ticks and radio marks fill in from their middle (`ChoiceRow`, `Theme.Motion.mark`).
- **A change that redraws the line has no red or green** (`PreviewLook.restyles`): font, size, Bold the stations, Bold the times, Use compact text and Round's background. Every word would light up and fight the change of shape, so those are the fade alone.

- What counts as changed is worked out word by word (`TextDiff.diff`: a time such as "9:20" or "7:16→7:35" is one word). The Rectangle colors words in its lines and the whole station row; Round colors the top, the number or the bottom (`RoundTint`); Inline colors words in its line.
- With Reduce Motion on, the new look is simply drawn, rows appear in place and marks swap.

## Inline room

`InlineRoom` (2026-12-02)

The real widget needs no measuring: it offers the line with fewer and fewer trains and iOS draws the first that fits. The in-app preview and its "The line has room for N now" note do, and they used a fixed 320-point line, which had room for two trains where the owner's phone showed three.

- **The rule, one for every phone:** the line's room is the screen's width less 28 points each side; the text is 22 points, regular; iOS keeps the short date in front with about 12 points after it.
- **What it rests on:** the owner's lock screen photo of 2026-11-29, from a 440-point-wide phone. Measured in it: the whole line 309 points long and centered, "Sun 29" 68 points wide, a 12-point gap. So a line of at least 309 points fits on 440; the 28-point margin (384 points of room) is an estimate that also makes room for the three trains seen.
- **The phone's text size changes nothing here.** The lock screen's date was not seen to follow it, and nothing documents that it does. `InlineRoom.fontSize(for:)` takes the text size and is the one place to change if it turns out to.
- **Not verified:** the true limit on any phone (a longer line may fit), other phone widths, and large text sizes.

## The warning sign

`DelayLevel`, `WarningSign` (`Shared/Board.swift`), `Board.signs(for:showsStation:)`, `Issue.severity`, `IssueWording.bigWords` (decided 2026-12-02)

One sign in two weights, and nothing at all when everything is fine. It replaced the "?" and "!" written after a line's name ("33rd?", "33rd!") and the triangle that stood in the top row.

| | Symbol | When |
|---|---|---|
| **Small** | `exclamationmark.triangle`, the outline | The line is 10 to 29 minutes late. PATH's live feed has none of the line's trains ("No live trains"). PATH has posted an issue about the line or the station that is not a big one. A day whose schedule is a guess (not a major holiday) |
| **Big** | `exclamationmark.triangle.fill`, filled | The line is 30 minutes late or more. PATH's latest word on an issue says suspended or suspension, no service, not running, bypassing a station, or single-tracking |

- **The minutes** (`BoardPlan.smallDelay`, `bigDelay`, `delayLevel(minutes:)`): how far the next live train is behind the latest scheduled train it could be. A short delay began at 5 minutes with a second step at 10 until 2026-12-02. A gap of 30 minutes or more was left unmarked until then as "a break in service"; to a rider it is a late train, only worse.
- **The words** are one list, `IssueWording.bigWords`, read as whole words in the issue's latest update (`Issue.severity`). An issue that began as a suspension and is down to residual delays is a small one again. A sentence that only says it is over does not count.
- **Muting** a kind of issue takes its signs off the widgets; muting delays also clears the signs worked out from live trains.

Where it goes:

- **Rectangle.**
	- An issue about **the station you leave from** (trains bypassing it, an elevator out): at the left of "From" in the top row (`Board.stationSign`).
	- An issue about **a line**: at the left of that line's name on its row. Both can show at once, and one issue can put both ("JSQ-33 trains are bypassing Grove St").
	- **A suspended line** reads "Suspended" where its times would be, and has no sign on its row.
	- **With the station row hidden**, the station's sign goes at the left of the first line's name. When that line has a sign of its own the heavier of the two shows; when that line is suspended, the next line carries it.
	- A row that only continues the line above (one line filling the room) has no sign.
- **Round:** one small sign at the top of the circle, where the triangle was: the heavier of the line's and the station's (`RoundFace.sign`). On Two lines it is the heaviest of both lines. **A suspended line** is the filled sign, the line's name where the number would be, and "Suspended" small under it, shrunk to fit and never cut. It is the same on every preset, and the station gives up its row for it.
- **Inline:** the sign leads the line, after iOS's date, outline or filled (`InlineFace.symbol`). No word is added: " · delays" ended the line until 2026-12-02. A suspended line reads "JSQ → 33rd Suspended" behind the filled sign. With "Show a warning sign" off there is never a sign. With two lines in the row, one sign stands for both.
- **VoiceOver** says the sign in words: "small issue or short delay", "big issue or long delay" (`DelayLevel.spoken`).

**Station or line?** PATH's alerts are free text with no field for where they apply. The widget reads the place from the wording the way the Issues tab does (`IssueMatcher.place`, moved to `Shared/` on 2026-12-02 so the widget can use it; `BoardPlan.apply(issues:)`):

- a **line** issue names a line code ("JSQ-33") that runs from your station to a destination shown; when PATH reports lines as delayed or suspended, those are the lines, and a line only said to be running normally is left out;
- a **station** issue names your station ("Journal Square", "JSQ", "Grove St");
- an issue that names **no line and no station** is taken to be about all of PATH, your station included, and shows at the station;
- an issue that only names **other lines or other stations** is not shown on the widget (it is on the Issues tab). Until 2026-12-02 any issue that named no line put the triangle in the top row, an elevator at another station included.

The last two are a reading of the brief, not the owner's words. `SignPlacementTests` holds each case.

## The top row

`BoardWidgetView.headerRow`, `BoardHeader` (`Shared/WidgetSupport.swift`; decided 2026-12-02)

- **"From J Sq" at the left**, the station bold, with no colon after it; **"9:16 AM ⟳" at the right**: when PATH's live times were last read, then the refresh symbol. They are two texts with the row's spare room between them. Until 2026-12-02 it was one run of text, "From J Sq: 9:04 PM ⟳".
- **"Schedule ⟳"** when the times are the schedule's alone: PATH's live feed has not answered in 30 minutes, or the entry is drawn past the timeline's first two hours.
- **The station's warning sign**, when it has one, leads the row, left of "From".
- **A tap anywhere on the row refreshes**, the station and the gap between the two texts included: the whole row is one button (`RefreshBoardIntent` in the widget, a refresh of the preview in the app). iOS ignores widget buttons while the phone is locked.
- The widget and the in-app previews draw the same view, so both changed.

## Legend

A grey banner under the carousel, above the settings, saying what each mark in the widget means: all of them at once, one under another (`LegendBanner`). Until 2026-11-30 it showed one mark per page with dots under it.

Each entry is a few words, with no bold-names entry (2026-11-30, on the owner's word that the explanations were too wordy):

- **Rectangle:** the refresh button ("Refreshes the times shown."); the outline warning sign ("Small issue or short delay"); the filled warning sign ("Big issue or long delay"); the arrival arrow ("Arrival time at that line's last stop.").
- **Round:** Now; the two signs; the station above the number.
- **Inline:** "JSQ → 33rd"; the arrival arrow; the two signs; why fewer trains may show than were set.
- **The two signs replaced three entries on 2026-12-02:** "33rd?" ("Short delay on this line."), "33rd!" ("Long delay on this line.") and the triangle's own ("An issue elsewhere, or an unconfirmed holiday schedule."); on Inline, "Warning and “delays”" and "Warning alone". The brief named the first two; the triangle's entries went with them, since the sign they described is now one of the two.
- **Each entry explains itself** when its text is pressed and held (2026-12-02): a sentence or two that says the mark plainly, for example the minutes behind each weight of the sign and where the sign sits on this shape (`WidgetView.legendTips`, `LegendEntryTests`). The banner around the entries still explains the legend as a whole when it is held anywhere else. One hold reaches both explanations: the inner one says it took the hold (`HoldMark.innerHeldAt` in `Rows.swift`) and the outer, which waits 0.08 s before opening, stands down. As first built the outer looked one run-loop turn later, which was too soon whenever it heard of the hold first: holding an entry opened the legend's explanation (found and fixed 2026-12-03, `testLegendEntriesExplainThemselves`). Watching for the finger landing instead (`updating` on the long press) was tried the same day and taken back: it stopped every drag that began on an explained view, the preset strip and the sheets among them.
- **Four entries were taken out earlier on 2026-12-02**, on the owner's word, counted in the Rectangle's order as it then stood (nine entries): the 1st "From J Sq: 9:04 PM", the 3rd "From J Sq: schedule", the 7th "33rd! Suspended" and the 8th "33rd ~9:20".
- **The X closes the whole legend for good**, on every shape. "Widget legend" under About in Settings brings it back and returns to the Widget tab; so does Restore defaults.

## A line that is suspended or has no live trains

Proposed 2026-11-30; both signals confirmed by the owner on 2026-12-02, and how they are drawn decided that evening.

- **Suspended** (`LineStatus.suspended`): an open, unmuted PATH issue of the suspension kind names the line (`BoardPlan.apply(issues:)`), and the live feed has no train for it. The Rectangle writes "33rd Suspended" in place of the times, with no sign on the row; the circle shows the filled sign, the line's name and "Suspended" under it; Inline writes "JSQ → 33rd Suspended" behind the filled sign. A live train on the line outweighs the alert: the trains show as usual (`BoardPlan.Group.status`).
- **No live trains** (`LineStatus.noLive`): inferred, so worded more softly. PATH's feed lists, for each station, only the destinations with a train coming; a line that is not running is simply missing from the answer, and nothing in the answer says "none". `LiveGap.isMissing` therefore asks for all of: the feed answered and lists a train at this station for another destination later than this line's first scheduled train plus five minutes (so this line's train would have been listed before it); the schedule has two or more of this line's trains due in the next twenty minutes; and none of them is listed. `LiveGap.confirm` shows it only once that has held for four minutes (`LiveGapLog`, `livegaps.json` in the App Group). Then the line keeps the schedule's times and gets the **outline warning sign** (`BoardPlan.Group.sign`). Until 2026-12-02 the times were marked "~" instead; that mark is gone from every widget.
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
- **The next two hours** are marked stale: every shape writes clock times, which do not go wrong by being read late, and the Rectangle's top row says "Schedule".
- **The last entry** says "Open PathGlance to refresh" ("Open PathGlance" above the clock, "Open app" in the circle).
- A count drawn more than 45 minutes after the timeline was made is flagged as the schedule's alone (`Board.isEstimate`), since a rebuild was due and has not come. Nothing draws that flag since "~" went on 2026-12-02; it is kept for whatever replaces the mark.

### When live times cannot be read

The Rectangle's top row shows when PATH's live feed last answered, not when the widget was drawn. If it has not answered in 30 minutes the right of the row says "Schedule" where the time was. Round and Inline have no such row, and since 2026-12-02 they show nothing for it: the "~" they wrote before a wait ("~4", "in ~4, 24 min") was removed with every other "~". With live times switched off nothing is marked. (`Board.isEstimate`, `SharedFeed.Look.liveMissing`; built 2026-11-30.) **Open:** whether Round and Inline should say anything when live times cannot be read.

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
- **Support the app:** Buy Me a Coffee, PayPal, Venmo, Cash App. Each opens outside the app; nothing is locked behind a tip. (decided 2026-11-23) The section shows in debug and TestFlight copies only (`AppInfo.showsSupport`, `AppInfo.distribution`): the App Store copy leaves the links to the website, since links to outside payment are only allowed on some storefronts. A TestFlight copy is told by the store it was issued by: StoreKit's `AppTransaction.shared` says sandbox for TestFlight, production for the App Store and xcode for a development run (`AppOrigin`, asked once at launch and kept; `AppInfo.distribution(isDebug:isSimulator:store:)` is the rule and is unit-tested). StoreKit answers a moment after launch, and may not answer at all; until it has, and whenever its answer cannot be verified, a release copy counts as the App Store's and the links stay hidden, so nothing disallowed can flash. No StoreKit configuration and no purchase is involved. Not yet seen on a TestFlight build. (2026-11-30; until 2026-12-03 it was read from the receipt's file name, "sandboxReceipt", which iOS 18 deprecated)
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
- **The sixteen rectangle presets**, the seven round and the six inline ones still wait for approval.
- **Round and Inline when live times cannot be read:** they show nothing since "~" was removed. The Rectangle says "Schedule".
- **The warning sign's size inside a line of text** on a real lock screen: it is drawn at the text's own size and has only been seen in the app's preview.
- **Not seen on a real lock screen:** the round and inline widgets, three lines and the Large size have only been drawn in the app's preview.
