# Widget and Settings

> **Where:** third tab; Settings is the sheet behind its gear button · **Code:** `WidgetView` (`PathGlance/Features/Widget/WidgetView.swift`), `SettingsSheet` (`SettingsSheet.swift`), `SettingNotes` (`SettingNotes.swift`), `LinesPreferredRows` (`Sheets/LinesPreferredRows.swift`), `MutedKindRows` (`Sheets/OptionViews.swift`), `TimetableArchiveView`, `DayTypeLogView` (`ArchiveViews.swift`), `WidgetPreviewCard`, `RoundPreviewCard`, `PreviewFeed` · widgets: `PathGlanceWidget/PathGlanceWidget.swift` · data: `WidgetLook`, `WidgetPreset` (`Shared/WidgetSupport.swift`), `WidgetShape`, `RoundLook`, `RoundPreset`, `RoundFace` (`Shared/RoundWidget.swift`), `LineParts`, `SlidingFit` (`Shared/LineParts.swift`), `WidgetStyle` (`Shared/Board.swift`), `PresetBook` (`PathGlance/Data/PresetBook.swift`), `WidgetWords`, `LookSummary`, `LegendBanner`, `InlineRoom`, `LookChange`, `PreviewMotion` (`LookDiff.swift`), `Carousel`, `PageDots`, `StripMetrics`, `PageDotMetrics` (`DesignSystem/UI/Carousel/`), `CountRow`, `CountEntry`, `pinnedFooter(id: "look", …)` ([the pinned footer](../shared/components.md#pinned-footer)) (`DesignSystem/UI/Rows/`)

> **Rules as specifications:** what each widget writes and how it is fitted is in [Widget rules](../shared/rules-widgets.md); every preset, setting, id, label, note and explanation, and how a look is stored, is in [Presets and settings](../shared/presets-and-settings.md). This page is the screen and the reasons; where the three disagree with the code, the code wins.

## Summary

- There are three lock screen widgets: **Rectangle**, which takes two slots, **Round**, which takes one, and **Inline**, above the clock (added 2026-11-29). iOS offers nothing wider than the rectangle. (decided 2026-11-26)
- The tab shows each as it will look, and everything that changes it. Underline tabs under the title pick the shape.
- **Every edit shows in its preset's preview at once and reaches the real widget only on Save** (typed and stepped counts included, since 2026-12-11). Each preset keeps its own unsaved changes (a draft) while the app lives; **Cancel and Save act only on the preset being viewed**, on the shape showing, and show exactly while what is viewed is not what that widget has saved. A preset left behind with a draft is marked "Unsaved". See [Drafts, Save and Cancel](#drafts-save-and-cancel).
- A preset is a ready-made look. Changing anything changes the preset in hand, and Save keeps the change with that preset. There is no separate custom look. (2026-11-27)
- **Every preset of a shape shows the same settings with the same ranges**: a preset is only a saved set of values. A setting keeps what you chose even while the widget has no room for it, and a note under it says why less is shown. (the owner, 2026-12-03)
- Everything that is not about the widgets' look is in the Settings sheet.

## The screen at a glance

`WidgetView`. Everything on the tab, top to bottom, with what names it for tests (accessibility identifiers) and what VoiceOver reads. The sections after this one say why each is the way it is.

### Structure

| Part | What it is | Identifier | VoiceOver |
|---|---|---|---|
| Live switch | The word "Live" over a small switch, at the title's left (on an iPad, moved clear of the window's controls) | `showsLiveData` | "Show live data in the previews", value "On" or "Off", a button |
| Title | "Widget", centered | | |
| Settings button | A round gear button at the title's right; opens the Settings sheet | `settingsButton` | "Settings" |
| Shape tabs | "Rectangle", "Round", "Inline" as underline tabs | `shapePicker` | "Rectangle widget", "Round widget", "Inline widget" |
| Pages | Three pages side by side, one per shape, in that order; one is on screen | | |
| Preset strip (per page, pinned) | The shape's presets as cards at lock screen size, each with its name under it | `lockScreenPreview`, `roundPreview`, `inlinePreview` | Only the chosen card's widget is read; the others are hidden from VoiceOver. While another tab shows, the whole strip is hidden from VoiceOver (decided 2026-12-24): pinned in the page's header bar, it was out of reach of the tab's own hiding, and a preset card ("Departure board") stayed in the tree over the Trains tab |
| Preset name | Under each card: "Packed", "Packed · Edited", or "Packed · Unsaved" with a dashed outline round the card | `preset-<id>`, `preset-round-<id>`, `preset-inline-<id>` | "Packed", "Packed, edited" or "Packed, unsaved changes"; a button; "selected" on the chosen one |
| Page dots | One dot per preset under the strip | `pageDots`, each `pageDot-<index from 0>` | "Preset 2 of 16, Packed"; "selected" on the current one |
| Legend (until closed) | A grey banner of marks and their meanings | `widgetLegend`; entries `legend-…`; the X `widgetLegendDismiss` | each entry's title and subtitle together; the X reads "Close the legend" |
| Sections | Fold cards in one order: Font, Font Style, Font Size, Time Format, Train Format, Line Format, Layout (Inline has the last four) | ids in [Sections and their order](#sections-and-their-order) | |
| Rows | Radios, ticks and counts inside the sections | every row's id is in [Presets and settings](../shared/presets-and-settings.md#settings) | a count row reads its value; its field is "`<row id>`-field" |
| Restore preset | The last row of each page | `restorePreset`, `restoreRoundPreset`, `restoreInlinePreset` | "Restore preset"; dimmed when there is nothing to restore |
| Cancel and Save | Two glass buttons over the bottom of the page, only while the preset viewed on this shape's page differs from what its widget has saved, and the keypad is down | `cancelLook`, `saveLook` | "Cancel changes", "Save" |
| Cancel and Save over the keypad | The same pair while the keypad is up, by the same rule | `countCancel`, `countSave` | "Cancel changes", "Save" |

Inside the chosen Rectangle card: the top row is a button, `previewRefresh`, read "Refresh the preview"; each line is a button with the line's spoken text and the hint "Shows these trains".

The page has 16 points at each side (`Theme.Spacing.contentSide`), 16 between sections (`Theme.Spacing.lg`) and 80 points of room under the last row, so the Cancel and Save buttons never cover it.

### States

| State | What shows |
|---|---|
| Fresh install | Rectangle page, every shape on Default, Live off (sample trains), the legend shown, sections open, no Cancel or Save |
| The viewed preset is not what the widget has saved (`AppModel.showsSaveButtons(shape)`) | Cancel and Save slide up from the bottom |
| Another preset of the shape holds unsaved changes | Its card has a dashed outline and reads "· Unsaved" |
| A count being typed | The numbers keypad; Cancel and Save move from the bottom of the page to over the keypad, and show while there is something to save |
| Preset edited (it differs from the way it is built, saved or not) | Its name reads "· Edited"; Restore preset is enabled on its page |
| Legend closed | No banner on any shape, until "Widget legend" in Settings or Restore defaults |
| Live on, no schedule downloaded | The Rectangle cards read "Download the schedule to see the widgets"; the circles "No trains"; the lines "No PATH trains" |
| Live on, no trains left today | The Rectangle shows its top row and "No upcoming trains"; the circle "No trains"; the line "No PATH trains" |
| Live on, refreshing after a tap on the top row | The chosen card's top row is at 0.4 strength until the answer comes |
| Phone on its side (compact height) | The strip is not pinned: it scrolls away with the settings, while the title and the shape tabs stay. On an iPad or a wide foldable, on its side too, it stays pinned (`PinnedPart.tall`, [Components](../shared/components.md#one-fade-a-page-held-once-2026-12-12)). The page's card runs to the screen's edges and its rows keep inside the side insets |
| Reduce Motion | Nothing slides or fades: new looks are simply drawn, rows appear in place |

### Interactions

| Gesture | Where | Result |
|---|---|---|
| Tap | Live switch | Flips between sample and live trains in every preview. Stored at once; not part of a look. |
| Tap | Settings button | Opens the Settings sheet |
| Tap | A shape tab | That shape's page slides in |
| Swipe sideways | Anywhere under the strip | The next shape's page; the tab's underline follows when the swipe rests |
| Swipe sideways | On the strip | Moves the strip, snapping to cards. The choice moves only if the chosen card left the screen. |
| Tap | A card that is not chosen, or its dot | Views that preset and brings it whole on screen. The preset left behind keeps its unsaved changes and is marked "Unsaved"; the widget stays on its preset until Save. |
| Tap | The chosen Rectangle card's top row | With Live on, reads PATH again. With Live off the sample stays. |
| Tap | A line of the chosen Rectangle card | Opens the Trains tab on that line (`AppModel.open(origin:target:)`) |
| Tap | A radio, a tick | Changes the look in hand; the preview shows it at once |
| Tap | "Show the station from", when on (Rectangle) | Asks first with the `hide-widget-header` guide |
| Tap | A stepper's minus or plus | One less or more, within the range |
| Tap | A count's field | Opens the keypad; see [Typing a count](../shared/presets-and-settings.md#typing-a-count) |
| Tap | A section's title | Folds or unfolds it; remembered |
| Tap | Restore preset | The preset in hand goes back to its built-in values, as an unsaved change |
| Tap | Save | The preset being viewed, with its unsaved changes, becomes the one this shape's widget is on and is sent to it. Nothing else is saved. |
| Tap | Cancel | The viewed preset's unsaved changes are dropped and the strip goes back to the preset the widget is on |
| Tap | The legend's X | Closes the legend for good |
| Press and hold | Almost anything: the Live switch, the Settings button, a preview strip, the legend or one of its entries, any row, Restore preset | A popover that explains it. For a tick or radio it also draws the widget's text with the option off and on. |
| Tap | The Widget tab's own tab bar button again | Scrolls the page to its top and closes the Settings sheet |

What Save, Cancel, choosing a preset and Restore preset do to the stored looks, exactly, is in [Presets, edits, Save and Cancel](../shared/presets-and-settings.md#presets-edits-save-and-cancel).

### Where each word comes from

One source for each, so a label is never written twice:

| Words | Source |
|---|---|
| Shape names | `WidgetShape.name` |
| Preset names and details | `WidgetPreset.builtIn`, `RoundPreset.builtIn`, `InlinePreset.builtIn` |
| Font and size names and details | `WidgetFontStyle.name`, `WidgetDensity.name` and `detail`; Round's size details `WidgetWords.roundSizeDetail` |
| Unit names and examples | `WaitUnits.name`, `example` |
| Row labels and explanations | written where the row is built, in `WidgetView.swift`; the two count titles and the typing tip are `WidgetWords.trainsTitle`, `linesTitle`, `typingTip` |
| Grey notes under rows | `SettingNotes` |
| Folded section summaries | `LookSummary.swift`, `FontEmphasis.summary`, `WidgetWords.sourceValue`, `WidgetWords.lineValue` |
| Legend entries and their explanations | `WidgetWords.legend`, `WidgetWords.legendTips` |
| "· Edited" | `WidgetWords.presetName` |
| The hide-the-station guide | `WidgetWords.hideHeaderGuide` |
| The widgets' own texts ("Schedule", "Suspended", "Open app"…) | `BoardHeader`, `LineStatus`, `WidgetTimeline`, `InlineFace.noTrains` |
| What a dot is called | `PageDotMetrics.label` |

The explanations of the three previews (press and hold a strip):

| Strip | Title | Tips |
|---|---|---|
| Rectangle | Lock screen preview | "These are the widget at the size it has on your lock screen, two side by side as there. Tap one to choose it, or swipe for more presets." / "Live, at the top left, chooses between sample trains and your trains right now." / "On the chosen one, tap the top row to refresh it and a line to see those trains." / "Changes you save stay with the preset. Restore preset, at the bottom, undoes them." |
| Round | Round widget preview | "These are the one-slot widget at the size it has on your lock screen, four across as there. Tap one to choose it, or swipe for more presets." / "It follows one line, chosen under Line Format." / "Changes you save stay with the preset. Restore preset, at the bottom, undoes them." |
| Inline | Inline preview | "This is the line above the lock screen clock, at its real size. iOS keeps a short date in front and sets the line in its own font, size and weight, so this widget has no font settings." / "Tap one to choose it, or swipe for another preset. It follows one line, chosen under Line Format." / "Changes you save stay with the preset. Restore preset, at the bottom, undoes them." |

Each of the three ends with a fourth tip, the same on every shape (`WidgetWords.unsavedTip`, 2026-12-11): "A dashed outline and Unsaved under a preset mean it has changes you have not saved. Go back to it to save or cancel them. Unsaved changes are dropped when the app closes."

Others: the Live switch, title "Live": "Off, the previews use the same sample trains every time, 4, 14 and 24 minutes away from Journal Square, so each preset shows what it was made to show." / "On, every preview shows exactly what the widget would show on this phone right now if you saved it." / "It changes only these previews. The widgets on your lock screen always show live data, whatever this is set to." The Settings button, title "Settings": "Your station, location and muted issues, the lines you prefer, the schedule, text size and restoring defaults." Restore preset: "Puts this preset back the way it came, undoing your changes to it." / "Like any change, it reaches the widget when you tap Save."

### Animations

Token names are `Theme.Motion` (see [Motion](../shared/ui.md#motion)). Every one is skipped under Reduce Motion.

| What moves | Token | Value |
|---|---|---|
| A shape's page sliding in after a tap on a tab; the strip scrolling to a card | `page` | snappy, 0.35 s |
| Choosing a preset, Cancel, Restore preset (many rows may change) | `section` | ease in and out, 0.5 s |
| A setting that moves one row (a note appearing) | `row` | ease in and out, 0.25 s |
| Closing the legend | `several` | ease in and out, 0.35 s (three rows' worth) |
| The Live switch changing the previews | `content` | smooth, 0.35 s |
| Cancel and Save sliding up from the bottom, fading | `sheet` | snappy, 0.3 s |
| The keypad's Cancel and Save fading in; which cards count as whole on screen | `mark` | ease out, 0.25 s |
| Bringing a typed count's row to the middle of the room | `row` | 0.25 s |
| Scrolling to the top on a second tap of the tab | `scroll` | smooth, 0.45 s |
| A preview changing from one look to the next | `PreviewMotion.swap` | ease in and out, 0.25 s (`Theme.Motion.shortest`); red held 380 ms, green 800 ms. See [How a change is shown in the preview](#how-a-change-is-shown-in-the-preview) |

## Title and menu button

"Widget", small and centered, with the round Settings button at its right: a gear (`HeaderSymbol.settings`; three lines until 2026-12-04, which read as a menu and not as settings). The button has room above the pinned preview. (decided 2026-11-23)

## Shape tabs

"Rectangle", "Round" and "Inline" as `UnderlineTabs`, the same tabs as the lines on Trains. The three shapes are pages side by side: tap a tab, or swipe anywhere under the preset strip, and the page slides across. A swipe on the strip moves the strip instead. (decided 2026-11-26)

## Preview and presets

The preview is a strip of the shape's presets, each drawn **at the size and spacing it has on the lock screen** (`Carousel` laid out by `StripMetrics`, see [UI](../shared/ui.md); the owner, 2026-12-03, replacing the one enlarged card in the middle of 2026-11-26). The preset's name is under each card and dots are under the row. It replaces the "Presets" row and its sheet.

- **Measured from the owner's lock screen photo** (2026-12-02, a 440-point-wide phone with two Rectangle widgets side by side): the first widget's text starts 43.7 points in and the second's 196 points after it. With the widget 172 points wide that is **36 points clear at each side and 24 between the two**. Other phones keep the margin's share of the width (36/440) and the widgets their real size (160 × 72 and 72 below 430 points wide), so the gap is what is left. **The 172 is iOS's documented size for the slot. The photo's text block is 155 points wide: iOS insets a widget's content 8 points at each side (settled 2026-12-04 from the Round crop, where the circle is 60 points in a 76-point slot). Both previews allow for it: the Round since that morning, the Rectangle since that evening.**
- **Rectangle: two cards whole on screen**, side by side as in the photo, and only a sliver of the next (12 points on the owner's phone) at the edge. Text is never shrunk.
- **Nothing is drawn behind a preview** (the owner, 2026-12-03, later the same day): the navy card every preview stood on is gone from all three shapes, because the lock screen has no such thing and it misled. The text stands straight on the strip in the app's own text color; the chosen item is marked only by its outline or ring and its tinted name.
- **The room at the two sides is equal**, wherever the strip rests: the first whole card is as far from the left edge as the last whole card is from the right, so the same amount of a neighbour shows at each side (`StripMetrics.sideMargin`; with the first preset chosen nothing is there to peek in at the left, and the room stays).
- **Round: four circles whole on screen**, in the band the two rectangles fill. Each is only the dim circle iOS draws, a plain grey (0.35), with no card behind it. The chosen one has a ring a little outside it.
	- **The circle is drawn at the size it really has: its slot less 8 points at every side** (`StripMetrics.roundContentSize`, since 2026-12-11 from `LockScreenRoom`; first built 2026-12-04 as a fixed 8-point margin). The four slots are still 76 points wide (72 below 430) and spaced as before; the circle in each is 60 (56). Until then the widget's view was drawn in the whole slot, so its text had 8 points more room on every side than on the lock screen, which is the extra padding the owner saw.
	- **Measured, not assumed:** in the owner's lock screen crop (`marketing/lockscreen/lock-round.png`, 3x, a 440-point phone) the circle is 180 pixels across, 60 points, and "21m, 42" has shrunk to the 46 points the view leaves it. iOS keeps a margin inside every lock screen widget's slot; the widget's own view, circle included, is laid out in what is left. The view, its insets (7 points at each side of the text) and its font sizes are the widget's own: the preview draws the very same view at the same size. The 56 for smaller phones is the same 8 points taken from 72, not measured.
	- **The Rectangle is drawn and fitted in the same margin** (the owner's decision, 2026-12-04; `StripMetrics.rectangleContentSize`, `WidgetPreviewCard.contentSize`). In the same photos its text starts 7.7 points inside its slot and its top row is 155 points wide, which is 172 less 8 at each side. The widget's view is laid out in **156 × 60 points** on the widest phones, centered in its 172 × 76 card; how many trains fit in a line is decided in that width, as on the lock screen. Until then the preview and the fit tests used the whole slot, so the real widget could show one train fewer than the preview.
		- **One rule sets it** (`LockScreenRoom`, `Shared/LockScreenRoom.swift`; the owner, 2026-12-11: "Can we use percentage from the total diameter instead of a hard coded"). Apple publishes the *slot* for every screen size (Human Interface Guidelines, Widgets, Specifications) and the app now uses that table (`LockScreenRoom.table`); it publishes **no margin** for lock screen widgets ("widgets use smaller margins ... on the Lock Screen"; `widgetContentMargins` "depend on the context" and has no documented values). So the room is, in order: **what the widget itself measured on this phone** (its view notes the size iOS laid it out in, `SharedStore.noteRoom`, tagged with the screen width the app reports; believed only when it is no larger than the slot and at least two thirds of it), else **the slot less the margins iOS keeps inside it, as the widget measured them on the owner's iPhone 17 Pro Max** (440 × 956, 2026-12-14): 158 × 60 in the Rectangle's 172 × 76, 7 points at each side and 8 above and below, and a 60-point circle in the Round's 76 (`LockScreenRoom.margins`, `circleMargin`). They are the system's own content margins, not padding of ours ([Widget rules](../shared/rules-widgets.md#the-room)). From 2026-12-11 to 2026-12-14 it was the slot's share from a photo (156/172 by 60/76), and before that a fixed 8 points (`StripMetrics.contentMargin`, gone).
		- **The card keeps the slot's size and place**, so the strip is spaced as the lock screen is (36 points at the sides and 24 between on a 440-point phone) and the chosen card's outline stands where it stood; the text now has the margin's air inside it. `contentMarginsDisabled` is not used: the widget keeps the margin iOS gives it.
		- **Nothing new decides what shows.** The widget's own fitting rules do, in the smaller width: a line names fewer trains, never smaller text. See [what changed](#what-the-smaller-room-changed).
		- **Taller than the room is not cut at the room.** The margin is room iOS leaves, not an edge: text taller than 60 points runs into it and is cut only at the slot's edge, in the preview as (it is assumed) on the lock screen. Every preset is at most 57 points tall; of all the fonts, sizes and options the tallest is 68.3 (Condensed, Regular, three lines), inside the 76.
		- **Other phones are assumed, not measured, until the widget has been drawn on them:** a 160 × 72 slot is taken to give 145 × 57 (144 × 56 until 2026-12-11), a 157 × 72 slot 142 × 57, a 153 × 68 slot 139 × 54; a 72-point circle slot 57 (56 before), a 68-point one 54. Screens newer than Apple's table take the nearest row: 440 the 430 row (measured), 402 the 393 row and 420 the 414 row (both assumed). **No preset's fitted train count changed** between 144 and 145 points (`RectangleFitTests.everyPresetNamesThisManyTrainsInTheRoom`); the 142-point room of 375-point phones is not pinned by a test. **Not verified:** that the widget's own measurement arrives and is the lock screen's (it has not been seen on a phone).
- **Inline: one line, centered,** as wide as the line above the clock (`InlineRoom`), plain text with nothing behind it and no clock under it. The date and the text are centered together as one line, as iOS does (the text was held to the left of its room until 2026-12-03).
	- **The chosen line is outlined, and the strip is tall enough to swipe** (the owner, 2026-12-04). The line is 28 points high, which made the strip hard to catch with a finger. It now has 8 points above and below it inside an outline like the Rectangle's, and 6 more outside (`StripMetrics.inlinePadding`, `inlineOverflow`, `inlineSwipeHeight`): 56 points above the name where a swipe can land. Until then it had no outline, on the reasoning that the one line on screen is the chosen one.
- **The first preset leads**, so at the start nothing peeks in from the left. On every shape it is **Default**: what a fresh install shows and what Restore defaults returns to (Round and Inline since 2026-12-04).
- **Tap a dot to go to its preset and choose it** (the owner, 2026-12-04; `PageDots`, `PageDotMetrics`). The dots look as they did, 6 points across and 6 apart. Each takes touches in a column as wide as the dots' pitch, 12 points (the first and last reach 16 points further out), and 44 points tall: 14 above the dot and 24 below. VoiceOver reads each as a button, "Preset 2 of 16, Packed".
	- **The room below the dots is inside the pinned strip.** A touch under a pinned bar's own frame goes to what scrolls beneath it (tried: a touch area that only stood out past the bar worked above the dots and not below). So the strip is 24 points taller under its dots, the settings start 24 points higher inside the scroll view, and the fade is measured from the dots, not from the strip's lower edge (`StripMetrics.fade`): the first row is where it was.
	- **The fade is the standard long ramp** (the owner's choice, 2026-12-11, replacing "nothing that scrolls can be read across the dots or the names" of 2026-12-04): what scrolls under the strip shows, blurred, through the dots, the names and the lower part of the cards. → [Components](../shared/components.md#the-widget-tabs-strip)
	- *Before 2026-12-11:* **Nothing that scrolls can be read across the dots or the names** (the owner's finding, 2026-12-04, on pictures taken with the keypad up: a note ran straight through the dots). The standard fade ends 14 points under the dots and comes on over 24, so across the dots it was only part-way on and the rows behind stayed sharp at about a fifth of their strength. Under a strip the fade is fully on from the dots upward and gone 14 points under them (the strip's short band (removed 2026-12-11) 0, `fadeEnd` 14; 4 and 18 until 2026-12-11, when the fade was reshaped: [Components](../shared/components.md#the-widget-tabs-strip)). The first card starts one vertical padding, 14 points, under the dots (12 until then), and its text 16 points further down.
	- **The strip is moved by distance** (`StripMetrics.offset(leading:)`). Asked to bring a far card to the leading edge by its id, it came to rest one card short, which a dot was the first thing to show.
- **Tap a card to choose it.** A card that only peeks in is brought whole on screen. **Swiping scrolls** and snaps to cards, and does not by itself change the choice: only when the chosen card has left the screen does the choice move, to the leftmost card still whole on screen if it left at the left and the rightmost whole one (not the one peeking in) if it left at the right (`StripMetrics.chosen`), once the strip has come to rest.
- **The chosen card** has its outline and its name in the tint color. A card that only peeks in is fainter as a whole (0.4, `StripMetrics.opacity`).
- **A Round look with "Show a background" off** keeps a trace of its circle in the preview (0.15 against 0.35, `StripMetrics.circleOpacity`), never none, so the eye still sees where the widget ends; its text is at full strength.
- Backdrops never take a tap (`allowsHitTesting(false)`): an earlier backdrop under the strip swallowed taps meant for the cards.

- **Each card is the widget itself**, drawn by the widget's own view at its real size, not enlarged (it was enlarged 1.6 times until 2026-12-03). All cards read one `PreviewFeed`. What they draw from is the [Live switch](#live-or-sample-trains)'s choice: sample trains, or this phone's trains now.
- **Nothing is drawn past the widget's frame:** each card clips to it, as the lock screen does. `RectangleFitTests` measures every Rectangle preset against the room (156 × 60 and 145 × 57; 144 × 56 until 2026-12-11), every font at every size with the options that add height against the slot (172 × 76 and 160 × 72), and pins how many trains each preset names in the room; `RectangleInkTests` looks for ink outside the slot. The owner saw the Large preset's text run past its card on 2026-12-02; no look measured taller than its widget, so that was not reproduced.
- **The chosen rectangle card's top row refreshes it**, as the widget's does. Neighbours are pictures. **A line does not open its trains here** (the owner, 2026-12-10): that is the lock screen widget's alone. Until then a tap on a line of the chosen card jumped to the Trains tab.
- **Presets are offered Default first, then A to Z by name**, on every shape (`PresetOrder`, the owner, 2026-12-10). The tables below list them in the order they were added. **No two draw alike**: `WidgetRulesDec10Tests.noTwoPresetsAreAlike` compares what each draws on the sample trains with its font.
	- **Every card is drawn the same way; only the chosen one takes touches** (`WidgetPreviewCard`, 2026-12-03). The owner saw the first row jump up and down when a swipe along the strip handed the choice to another card. It was the newly chosen card's top row: chosen, it was a button, and not chosen, bare text, so changing the choice took the row out and put it back, and it slid as any row that comes or goes does. Seen in a recording of the simulator before the fix and gone after it. The settings under the strip were not moving: `testSwipingThePresetStripDoesNotMoveTheSettings` holds that, and the strip's height, for Rectangle and Round. Round and Inline cards never differed between chosen and not.
- **Edits stay with their preset.** An option changed while a preset is in the middle changes that preset: the card stays where it is and its name gains "· Edited". Save sends it to the widget and keeps it with the preset (`PresetBook.edits`, by preset id, one book per shape). A preset back at its built-in values has no entry. (decided 2026-11-27, replacing the Custom card of 2026-11-26)
- **Turning to another preset drops nothing** (the owner, 2026-12-11; until then what was not saved on the one left behind was dropped with no question). See [Drafts, Save and Cancel](#drafts-save-and-cancel).
- **Restore preset**, the last row under each shape's settings, puts the preset in hand back to its built-in values. It is an edit like any other: the preview shows it at once, Save sends it, Cancel undoes it. It is greyed out when the preset has nothing to restore.
- **Taking over from older builds** (`PresetBook.resolve`): a saved look that matches no preset becomes edits on the first preset of its shape (Default). The spare custom look those builds kept does too, unless the first preset is the one in use as built: what the widget shows is kept. The old keys (`customWidgetPreset`, `customRoundPreset`) are read once and removed.
- **Pinned:** the strip stays under the tabs while the settings scroll beneath it, over one fade with the header, the standard long ramp measured from the strip's dots, ending 10.5 points under them (the first row begins 14 under) (see [Glass headers](../shared/ui.md#glass-headers)); a phone on its side has too little height for that, so there it scrolls with the rest. (decided 2026-11-23)
- **The strip and its dots stay put when Cancel and Save come** (decided 2026-12-24; cause found 2026-12-21). The page's bottom room (`bottomRoom()`) is a content margin, and a content margin reaches every scroll view inside the view it is set on: the strip, pinned in the page's header bar, is one. So the room under the strip's cards grew by about 72 points as Cancel and Save came, the dots dropped, a gap opened under the cards and the settings jumped. The strip's scroll view now sets its own margins above and below to 0 (`Carousel`, `.contentMargins(.vertical, 0, for: .scrollContent)`), so the dots stand `Theme.Spacing.sm` (8) under the cards whatever the page sets. At rest the strip now sits 5 to 6 points higher than before, where a few points of that room had always been under the cards. Seen in simulator video frames before and after; held by `testDefaultLeadsEveryStripAndDotsChooseAPreset` (the dots' and the cards' tops do not move when a dot's choice brings Cancel and Save; it failed by 72 points without the fix). Not verified on a phone ([watchlist](../watchlist.md)).
- **Station names are heavier than times:** the station in the top row ("From **J Sq**") and each line's destination ("**33rd**") are bold; the times stay medium (`WidgetFontStyle.nameWeight`, `BoardLine.nameLength`). It applies to the Rectangle and the Round (Inline's text is iOS's), the previews and every preset. The lock screen keeps weights but not colours, which is why this is done with weight. (decided 2026-11-25)

### Rectangle presets

| Preset (`id`) | Detail | Font | Size | Times | Arrival | Most trains per line |
|---|---|---|---|---|---|---|
| Default (`default`) | Full times, compact | Standard | Compact | Full | no | as many as fit |
| Packed (`packed`) | Shortened times, as many trains as fit | Condensed | Compact | Shortened | no | as many as fit |
| Large (`large`) | Regular size, three trains a line | Rounded | Regular | Shortened | no | 3 |
| Next train (`arrivals`) | The next train and when it arrives | Standard | Regular | Full | yes | 2 |
| Departure board (`board`) | Monospaced, columns line up | Monospaced | Compact | Shortened | no | as many as fit |
| Schedule (`timetable`) | Serif, like a printed schedule | Serif | Compact | Full | no | as many as fit |
| Soft (`soft`) | Rounded text, full times | Rounded | Compact | Full | no | as many as fit |
| Commuter (`commuter`) | When the next train arrives, then as many as fit | Condensed | Compact | Full | yes | as many as fit |
| Next two (`nexttwo`) | Big and rounded, only the next two trains | Rounded | Regular | Full | no | 2 |
| Terminal (`terminal`) | Big monospaced text, up to four trains | Monospaced | Regular | Shortened | no | 4 |
| Headline (`headline`) | Big serif text, up to three trains | Serif | Regular | Shortened | no | 3 |
| Three lines (`threelines`) | No station row, a third line of trains (Number of lines 3) | Standard | Compact | Shortened | no | as many as fit |
| Countdown (`countdown`) | Minutes until each train on both lines: "33rd 4m, 14, 24" | Standard | Compact | Minutes, "h m" units | no | as many as fit |
| Ride time (`ridetime`) | The wait, then the ride to the last stop on the first train: "33rd 4m→22m, 14" | Standard | Compact | Minutes, "h m" units | ride time | as many as fit |
| My line (`myline`) | One line on one row, large: Number of lines 1, Fill the room off | Rounded | Extra large | Shortened | no | 3 |
| Night owl (`nightowl`) | AM or PM after every time: "11:50 PM, 12:10 AM" | Standard | Compact | Full, AM and PM on every time | no | as many as fit |
| Bold times (`boldtimes`) | The times as heavy as the stations (added 2026-12-10) | Standard | Compact | Full | no | as many as fit |

**A line is made 12% smaller before a train is dropped** (`BoardFit`, the owner, 2026-12-10: "I don't mind the font size shrinking a little bit"). The widget tries each number of trains at full size and then at 88%, the most first; one train a line is never shrunk this way, and if even that does not fit it shrinks as far as it must, as before. Until then the text was never shrunk, so a preset could leave room unused. The counts pinned in `RectangleFitTests` are of the full-size tries.

Source: `WidgetPreset.builtIn`; each preset's exact `detail` string, every field and what it reads on the sample trains are in [Presets and settings](../shared/presets-and-settings.md#rectangle-presets). Sixteen: the last four were added on 2026-12-02 from ideas the owner asked to see built, under working names until they pick (ids do not depend on the names). My line and Night owl brought two options with them: one line alone (now Number of lines to show at 1, with Fill the room off) and "Show AM and PM after every time" (see Look settings). The preset definitions were moved to the new fields on 2026-12-02 with nothing changed in what they draw; `PresetTableTests` pins every field of every preset and what each reads on the sample trains. Three lines is the only one with From station off, added 2026-11-29 to use the room it leaves. Roomy was added and removed the same day; anyone on it is back on Default. (decided 2026-11-23; still waiting for the owner's approval of the set)

### What the smaller room changed

Trains named on each line, on the sample trains, before (the whole slot) and after (the room inside it), from `RectangleFitTests.trains`. Nothing else about a preset changed: no font, size or row. The counts are as pinned since a line is tried 12% smaller before a train is dropped (`BoardFit`, 2026-12-12); this table still showed the counts of 2026-12-04 until 2026-12-18, when the test that checks it was first run since then.

| Preset | Widest phones: 172 → 156 points | Other phones: 160 → 145 points |
|---|---|---|
| Default | 3 → 3 | 3 → 3 |
| Packed | 6 → **5** | 5 → **4** |
| Large | 3 → 3 | 3 → 3 |
| Next train | 2 → **1** | 1 → 1 |
| Departure board | 4 → 4 | 4 → 4 |
| Schedule | 4 → 4 | 4 → **3** |
| Soft | 3 → 3 | 3 → 3 |
| Commuter | 3 → 3 | 3 → **2** |
| Next two | 2 → 2 | 2 → 2 |
| Terminal | 4 → **3** | 3 → 3 |
| Headline | 3 → 3 | 3 → 3 |
| Three lines | 4 → 4 | 4 → **3** |
| Countdown | 5 → 5 | 5 → **4** |
| Ride time | 4 → **3** | 3 → 3 |
| My line | 3 → 3 | 3 → **2** |
| Night owl | 2 → 2 | 2 → **1** |
| Bold times | 3 → 3 | 3 → 3 |

- **On the widest phones, the owner's among them, four presets name one train fewer**: Packed, Next train, Terminal and Ride time.
- **On other phones seven do**: Packed, Schedule, Commuter, Three lines, Countdown, My line and Night owl. That rests on the assumed room (145 points); if iOS leaves those phones more, the preview shows one train too few. Ride time was among them until the line was tried smaller first (2026-12-12): it now names three in both (corrected here 2026-12-18).
- Night owl, made to show AM and PM after every time, has room for one time a line on the smaller phones and two on the widest.

### Round presets

| Preset (`id`) | What the circle shows | What it sets, from the defaults | Font |
|---|---|---|---|
| Default (`default`) | From station, "4 min", the line | nothing: every setting at its default | Standard |
| Clock time (`clock`) | From station, when the next train leaves, the line | Show clock times | Standard |
| Next two (`nexttwo`) | the station, "4m, 14", the line | Number of trains to show 2 | Rounded |
| Two lines (`twolines`) | two lines, each with the minutes until its next train: "33rd 4m" over "WTC 7m" | station off, Number of lines to show 2 | Condensed |
| Arrival (`arrival`) | clock times: when the next train leaves, and under it when it reaches the end of its line ("9:20", "→9:42") | Show clock times, Show the arrival at the last stop | Standard |
| Big number (`bignumber`) | the wait as large as it goes ("4 min"), the line under it | station off, Show the line under the number | Standard |
| Bare (`bare`) | Default with no circle behind it | Show a background off | Standard |
| Ride time (`ridetime`) | the wait and, under it, how long the ride is ("4m", "→22m") | Show the ride to the last stop, "h m" units (added 2026-12-10) | Standard |
| Night owl (`nightowl`) | when the next train leaves, with AM or PM | Show clock times, Show AM and PM (added 2026-12-10) | Standard |

Source: `RoundPreset.builtIn` (fields and sample readings in [Presets and settings](../shared/presets-and-settings.md#round-presets)); the wording is worked out by `RoundFace.make`, specified step by step in [Widget rules](../shared/rules-widgets.md#building-the-face). Under a minute reads "Now"; an hour or more away reads "1h 5m". Seven presets.

- **Default leads, and the two presets that drew the same are gone** (the owner, 2026-12-04). Default was added that morning as a new first preset beside Round's Minutes and Inline's Clock times, which held the same values; that evening the owner had the two removed.
	- **Whoever was on one is on Default, with the edits they had saved on it** (`PresetBook.retiring`, `RoundPreset.retired`, `InlinePreset.retired`, applied in `AppModel.loadPresets` before anything else is worked out). The widget goes on showing exactly what it showed.
	- **If Default had edits of its own, the chosen preset's look wins** and Default's own are dropped: what the widget shows is kept, the rule everywhere else in the book. That holds when the chosen one was as built too: Default is then as built.
	- **A removed preset that was not the chosen one** hands its saved edits to Default only if Default has none of its own and is not the preset in use (which would change the widget). Otherwise they are dropped: there is nowhere to keep them.
	- **Once.** The new id and edits are written down at that launch, so the next finds nothing to move; doing it twice gives the same as once, and a phone that never had either preset is given back what it stored (`RetiredPresetTests`, `StoredDefaultPresetTests`).
	- The ids are per shape: Round's Clock time (`clock`) and Inline's Minutes (`minutes`) are other presets and stay.

- **A Round look is plain settings and nothing else** (the owner, 2026-12-03). Until then a look also had a kind of face (`RoundContent`: minutes, clock, next two, two lines, arrival, big number) that no setting could change, so some rows were missing or greyed on some presets. Each kind is now the settings in the table, and every row is on every preset.
- **Looks saved by older builds read as the settings their face stood for** (`RoundLook.init(from:)`, the `content` key is read and never written), so they draw as they did and no preset reads "Edited" (`SameSettingsMigrationTests`). The faces removed earlier (countdown ring, Wait and time, Badge, There by) still read as Minutes.
- **What is drawn when settings compete for the circle's two small rows**, in this order of priority: the station, then the arrival or the ride time, then the number of lines, then the number of trains (`RoundLook.lineCount`, `trainCount`, `drawsArrival`, `drawsRide`, `drawsPeriod`, `drawsLineBelow`). What is set is kept; a note under the row says why less shows.
- History: Badge, There by and Bare were added on 2026-12-02, and Badge and There by removed again that evening. Wait and time was added and removed on 2026-11-29, the Countdown ring removed, Arrival and Big number added. (built 2026-11-26. **The fonts are a default waiting for the owner's answer.**)

## Drafts, Save and Cancel

`PresetDesk` (`PathGlance/Data/PresetDesk.swift`), `AppModel.rectangleDesk`, `roundDesk`, `inlineDesk`, `WidgetWords.presetMark`, `pinnedFooter(id: "look", …)` ([the pinned footer](../shared/components.md#pinned-footer)) (the owner, 2026-12-11; the rules as a table are in [Presets and settings](../shared/presets-and-settings.md#presets-edits-save-and-cancel))

- **Each shape's widget has a saved state**: which preset it is on, and that preset's saved settings. Only Save changes it, and only it reaches the lock screen.
- **Each preset can hold a draft**: whatever was changed on it and not saved (counts typed or stepped, ticks, radios, the line it follows, Restore preset). **A preset's card always draws saved plus draft, at once.** "Only update the actual lock screen widget after saving. But toggles/radios should update the preset's preview immediately."
- **Cancel and Save show exactly while what you are looking at is not what the widget has saved**: the viewed preset has a draft, or it is not the preset in use. Choosing a preset waits for Save too: "selecting another preset preview does not switch the lock screen widget until save button is tapped".
- **Both act only on the preset being viewed.** Save makes it, with its draft, the saved one in use. Cancel drops its draft.
	- **Cancel also goes back to the preset in use** (confirmed by the owner, 2026-12-11): otherwise Cancel on a preset that was only looked at would do nothing and leave the buttons standing. If the preset in use holds a draft of its own, the buttons are still there for it, and its own Cancel drops it.
- **Drafts on other presets stay, and their cards say so**: a dashed outline in the accent colour and "· Unsaved" after the name. The solid outline keeps meaning "the one you are viewing"; the viewed card never carries the unsaved mark, since Cancel and Save are there. Going back to the card brings its buttons back; Save or Cancel there takes the mark away.
	- **Why dashed and not yellow:** the owner asked for a yellow outline and then said yellow is used too often now (a line colour, the banners). A dashed outline in the same accent reads as "the same kind of mark, not finished", needs no new colour, and survives colour blindness. The form is one setting, `WidgetWords.unsavedStyle` (`dashedOutline`, `colouredOutline` in purple, or `dot`), for the owner to switch.
	- **"Edited" and "Unsaved" are two things.** "Edited" says the preset differs from the way it is built, and Restore preset undoes that. "Unsaved" says it holds changes the widget does not have, and Save or Cancel settles that. A card with both reads "Unsaved": there is room for one word and that one asks for something. Once saved it reads "Edited".
	- Press and hold a strip: its explanation's last line says what the mark means and that unsaved changes are dropped when the app closes.
- **The three shapes follow the same rule separately.** Each page has its own saved state, viewed preset and drafts; the buttons belong to the page showing, and Save on one page sends nothing for another shape. (Until 2026-12-11 one Save sent all three.)
- **A relaunch drops every draft**, viewed or not ("if the app needs to be relaunched, we can drop the unsaved changes"): nothing of a draft is stored. Restore defaults drops them too.
- **Seen** in the simulator, driven from inside the app (`/tmp/pathglance-shots/v11/A-*`); no touch was made and no UI test was run. `testPresetDraftsStayWithTheirPresetUntilSaved` walks it by touch.

## Live or sample trains

`liveSwitch` in `WidgetView`, `AppModel.showsLiveData`, `SampleBoard`, `PreviewFeed` (decided 2026-12-02)

- **"Live", at the title's left**, opposite the Settings button: the word over a small switch (stacked since 2026-12-02), one control, so a tap on either flips it; VoiceOver reads "Show live data in the previews, On" or "Off". It is not a row in the settings and not part of any look.
- **Off, which is how it starts:** every preview draws `SampleBoard`: from Journal Square, counted from the present minute (decided 2026-12-14; a fixed 9:16 AM on a Monday until then), trains to 33rd Street in 4, 14, 24… minutes, to World Trade Center in 7, 17, 27… and to Newark in 9, 24, 39…, rides of 22, 12 and 14 minutes, no delay and no issue. A preset then always shows what it was made to show. The press-and-hold explanations draw from it too.
- **On:** every preview draws exactly what the widget would show on this phone right now if saved: your station, PATH's live times, open issues.
- **It changes only the in-app previews.** The widgets on the lock screen never read it: they always draw live data. The switch's explanation says so.
- **One sample, built as the live board is** (decided 2026-12-14, the owner: "Make sure the Inline settings … are applied the same way to both the live preview and the non-live (sample) preview, and the sample stops using hard-coded text"). Its trains are times counted from a moment (`SampleBoard.board(style:now:)`), and the board goes through the same rows and faces as this phone's trains (`BoardRow`, `InlineFace.make`, `RoundFace.make`), with the same look; nothing of a preview's text is written out. `InlineSampleAndLiveTests` holds that for the Inline widget: for twelve settings, the sample and the live line read alike, digits aside. Tests and screenshots use the same sample (`-sampleWidgetData YES` forces it whatever is stored), so a preview test never depends on what PATH is running; tests count it from the fixed morning (`SampleBoard.now`).
- **The live previews keep time.** `PreviewFeed.tick` moves their clock on every 15 seconds while the tab is open and asks PATH again every two minutes. Until 2026-12-02 the clock stood still from the last refresh, so a preview opened as a train left kept saying "Now" for as long as the tab stayed open.
- **"Now" never hides other text** (`NowHidesNothingTests`). A train under a minute away reads "Now"; set to two trains, the circle reads "Now, 14m" (it said only "Now" until 2026-12-02, which is what the owner saw on Next two). The Rectangle and Inline already wrote "Now, 14 min, 24". The widgets and the previews share this code, so the fix is in both.
- Restore defaults turns Live off again.

## Look settings

Each group is a `FoldCard` that folds away and remembers it; folded, it shows its current value. Only the shape's own groups are here. What every shape shares (the lines, muted issues) is in the Settings sheet, and favorite stops are starred in the station list. (2026-11-27)

### Sections and their order

One order on every shape (decided 2026-12-02):

| Section (`FoldCard` id) | Rectangle | Round | Inline |
|---|---|---|---|
| **Font** | `widget-font` | `round-font` | none |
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
- **Every preset of a shape shows the same rows with the same ranges** (the owner, 2026-12-03). A row is never taken away, narrowed or greyed because of another setting: it keeps what you chose, the widget shows what fits, and a grey note under the row says why (`SettingNotes`): "Used with clock times.", "Used with minutes left.", "Used while Show min and hr is on.", "Showing 2: the station takes a row.". `testEveryPresetOfAShapeHasTheSameRows` walks presets of each shape and checks the rows.
- **Options that depend on another sit under it, set in** (`dependent(on:turningOn:)`, in the design system's `Rows.swift`), and stay there whatever it is set to. Until 2026-12-03 they slid in and out with it (the options under "Show clock times" went away when "Show minutes left" was chosen), and the trains stepper was greyed on two Round presets.
	- **While the option above is off they are disabled** (the owner, 2026-12-10; `DependentRule`): drawn greyed, a tap changes nothing, a press and hold still explains them, and what they hold is kept and ignored. That covers the rows under Show clock times and Show minutes left, the AM and PM after every time under Show AM and PM, and the hr min and h m radios under Show min and hr. Rows under rows are off when either is.
	- **The option to keep them usable** (`turningOn:`): a tap turns the row above on first (a radio above is chosen, so the one chosen before is not), then this row on if it was off, and the rows do not look disabled. Round's font and size choices under "Choose your own" use it, as they always behaved. To become FolledoUI's default behaviour (iOS-65).
	- Only the radio and check rows follow this; a number row under an option does not yet.
- **Every row explains itself when pressed and held** (`infoPopover`). For a tick or a radio the explanation carries a small picture of the widget's text with the option off and on: what it adds is green, what it takes away is red and struck through (`TextDiff.merged`, `EffectPreview`). The picture is worked out from the look in hand when the popover opens. Fonts, sizes and the trains stepper have words only; the lines steppers show one line against the most.
- **Each shape owns its settings.** Nothing set on the Rectangle changes Round or Inline unless Round is told to follow it (below).

### Font, Font Style, Font Size

- **Font** (Rectangle, Round): Standard, Rounded, Monospaced, Condensed, Serif (`WidgetFontStyle`). Sets the typeface of the whole widget.
- **Font Style** (Rectangle, Round; 2026-12-02): **Bold the stations** (on: the station in the top row and each line's name, as always) and **Bold the times** (off: clock times and waits). Stored with the look (`WidgetStyle.boldStations`, `boldTimes`; `RoundLook` has its own). Bold text is wider, so a line may hold one train fewer. On Round, off, names are medium; on, the time or wait is bold instead of semibold.
- **Font Size** (Rectangle, Round): Compact ("Smaller text, more trains"), Regular ("Larger text, fewer trains") or Extra large ("The largest text, fewest trains"). On the Rectangle the text is never shrunk to fit: larger text simply shows fewer trains.
- **Round's Font and Font Size are each two radio rows** (`sourceRows`): **Use the same as Rectangle** (it says what that is now) or **Choose your own**, with the choices under it. Following the Rectangle, the widget takes the font or size of the Rectangle's saved look when it draws (`RoundLook.resolved(rectangle:)`). Compact, Regular and Extra large scale the circle's text (`RoundLook.textScale`), and text that would run over the circle is still shrunk. (2026-11-30)
- **Inline has no Font, Font Style or Font Size section** (the owner, 2026-12-03, built 2026-12-04). iOS draws the line above the clock in its own font, size, weight and color, as it does the date, so there is nothing to choose; that is also why station names are not bold there. Until then a Font section held one row, "iOS sets the font and size of this widget", which read as a setting that did nothing. The preview's own explanation (press and hold it) still says iOS sets the font. `InlineLook` never stored a font, so saved looks are untouched.

### Time Format

`timesCard`, on every shape. The option that is alike under each radio comes first and is named alike; what belongs to the last stop comes second (2026-11-30):

- Both sets of options are always in view; the ones under the radio that is not chosen say what they wait for ("Used with clock times.", "Used with minutes left.").
- **Show clock times** (the default except on the minute presets). Under it:
	- **Show AM and PM:** after the last time on the line, and before that after the last time on each side of noon or midnight: "7:16, 7:30, 7:50 PM", "11:50 PM, 12:10, 12:30 AM". Every time reads with the next AM or PM to its right. With an arrival: "7:10→7:33, 7:30 AM"; leaving and arriving on different sides, "11:50 AM→12:13, 12:10 PM" (`CompactTimes.string`). Off by default. On Round it sits under the time when that row is free and small beside it otherwise; with two lines there is no room beside a line's name and the note says so (`RoundLook.drawsPeriod`).
	- **Show AM and PM after every time** (Rectangle only; 2026-12-02, `WidgetStyle.periodOnEvery`; "Show it after every time" until that evening), set in under Show AM and PM and used while that is on: "11:50 PM, 12:10 AM" instead of AM or PM once at the end. Night owl starts with it on.
	- **Show the arrival at the last stop** (every shape; "Show last stop's arrival time" until 2026-12-02): when the first train reaches its last stop, joined to the first time by an arrow and nothing after: "7:16→7:35, 7:30". On Round (a row since 2026-12-03; before, only the Arrival preset had it) it is "9:20" over "→9:42": it takes a row and follows one train, so the circle then holds one line and one train (`RoundLook.drawsArrival`).
- **Show minutes left.** Under it:
	- **Show min and hr** ("Show units" until 2026-12-02; on by default) and, under it, two radio rows that are used while it is on: **hr min** and **h m** (`WaitUnits`, `WaitFormat`). The unit is written once for each kind of wait, on the first: "20 min, 50, 1 hr 20 min, 1 hr 50" or "20m, 50, 1h 20m, 1h 50" (`CompactTimes.minutes`). Off, every wait is bare minutes, an hour or more included: "20, 50, 80". Off is the tick itself, so there is no "Off" row under a tick that is on. Round's Two lines writes "33rd 4m" whatever the style, since there is room for one letter only.
	- **Show the ride to the last stop** ("Show last stop's duration" until 2026-12-02; off by default): how long the first train takes from this station to its last stop, joined to the first wait by an arrow: "20m→23m, 50" (`BoardRow.ride`). It is the schedule's usual ride, not a live figure. On Round it needs the row under a single wait, so it is drawn with one train, the station hidden and "Show the line under the number" off (`RoundLook.drawsRide`); otherwise its note says what it waits for.
	- A wait is counted from the timeline entry's own time, and the widget asks to be redrawn every minute. Under a minute is "Now".
- **Never a wait and a clock time together.** A train an hour or more away is hours and minutes, never a clock time. Round's arrival belongs to clock times: with minutes left chosen it waits.
- On Round, "min" is never dropped to make room: with the station shown the line sits under the number and the unit moves beside it, small (`RoundFace.suffix`), and the text shrinks to fit. From an hour on a wait reads "1h 5m" in the circle whatever the unit style; with units off, "65".

### Train Format

- **Number of trains to show** (first on every shape; "Show up to N trains" until 2026-12-02). The row is `CountRow` ([UI](../shared/ui.md#rows)), laid out as the system's own Settings lays out a stepper row (the owner, 2026-12-03): the name at the left, then what it is set to, then the system's stepper, untinted. Nothing in the row is blue.
	- **It has no note under its name, on any shape** (the owner, 2026-12-04; until then a grey line gave the shape's limit or why fewer showed). What the widget does with the number is in the row's explanation, on a press and hold. "Number of lines to show" keeps its note.
	- **The value is a field that can be typed into, as copies are in the Print sheet** (the owner, 2026-12-04). It stands in a thin outline (one point, the separator's color) and is exactly as high as the stepper beside it, whose height it takes. A tap opens the numbers-only keypad; the first digit typed takes the place of the number there.
		- **Only digits get in**, typed, pasted, dictated or from a hardware keyboard: the field is UIKit's and every change passes through `CountEntry` before it is made. A paste with no digit in it changes nothing; "1a" leaves "1".
		- **Held to the row's range as it is typed:** a number over the most becomes the most, the field shows it and the phone gives a warning tap.
		- **Zero is never allowed** (`CountEntry.typed`): a change that would leave the field reading zero ("0", "00") is refused, the field goes back at once to what it held, and the phone gives the same warning tap. A zero in front of another digit is only dropped, so a pasted "05" is 5, and a zero typed in front of a number changes nothing and warns of nothing. A zero after a digit is part of the number ("10") and is held to the most like any other, so "30" on the Rectangle becomes 8. A refused zero has typed nothing: the next digit still takes the place of the whole number.
		- **A typed or stepped count shows in the preview at once and is unsaved** (the owner, 2026-12-11: "the lock screen preview in WidgetView should show the new values of the field, but the lock screen widget will still show whatever the last saved values are"). It is part of the viewed preset's draft, like a tick. From 2026-12-04 to then the preview waited for Save and the number was "pending" in the field only.
		- **Cancel and Save show exactly while the number is not the one saved for the preset** (with nothing else unsaved on it). With 8 saved: an erased field shows nothing and the preview is 8's; 9 snaps to 8 and shows nothing; 2 shows them and the preview is 2's; the keypad going leaves them and the 2; 8 takes them away. An erased field is the saved number again (`CountEntry.count(after:saved:)`).
		- **One pair.** With the keypad up they stand over it (the pinned footer in the bar's place, `countCancel` and `countSave`); with it down, over the bottom of the page (`pinnedFooter(id: "look", …)` ([the pinned footer](../shared/components.md#pinned-footer)), `cancelLook` and `saveLook`). They are the page's Cancel and Save: [Drafts, Save and Cancel](#drafts-save-and-cancel).
		- **A touch anywhere else keeps the typed number, unsaved, and does what it would have done** (the owner, 2026-12-04). A tap taps what is under it, a scroll scrolls the page, a swipe on the strip moves the strip, and the keypad goes. Nothing lies over the screen: the field only watches the window's touches while it holds the keypad (`TouchWatcher` in `CountRow.swift`, `OutsideTouch` for when the keypad goes). A touch that travels more than 10 points is a scroll or a swipe and puts the keypad away as it starts; one that lifts where it landed is a tap and puts it away as it lifts, in the same turn as the tap is counted, so what was tapped has not moved under the finger. A touch that began as a tap and became a swipe is only ever a swipe: the watcher makes no tap of its own. Opening the other row's field, and another tab coming forward, leave the number pending too.
		- **The stepper changes the count the same way**: the preview follows − and + at once, and the stepper and the field always show the same number. The note under "Number of lines to show" and a folded section's summary describe what is shown, saved or not.
		- **The row comes to rest once** (`WidgetView.shapePage`, `WidgetWords.keypadIsUp`): when the keypad starts to rise the page is told its full height in one step, and the row is then scrolled to the middle of the room between the pinned strip and the bar's place. The bar's room is held from the start, in the tab bar's place, so the buttons appearing later move nothing. Until 2026-12-04 the row was scrolled when typing began and again when the keypad had risen.
		- **Putting the keypad away redraws nothing that has not changed.** The owner found taps and swipes ignored for about a second afterwards. Besides the swallowed touch, closing the field wrote the count back even when it was the same number, and the model then told every screen to draw again while the keypad left. Measured in the simulator, from inside the app: the main thread did not answer for about 200 ms as the keypad closed, and for 0 to 50 ms after the change (a row no longer writes its count at all; the Widget tab does not read the typing session; `ContentView.BottomBar` keeps one height; Trains and Issues ignore the keyboard's inset). Not measured on a phone.
		- **Neither the row's height nor the stepper's place changes with the value or while typing**: room is held for the row's largest number. On the Rectangle the name still wraps to two lines beside the field and the stepper.
		- The field is "`<row id>`-field" for tests (`maxTimesStepper-field`); VoiceOver reads it with the row's name.
	- **Rectangle: 1 to 8**, counted on each line (`WidgetStyle.maxTimes`). **At 8, the most, the row reads 8** (it read "As many as fit" until 2026-12-04; the words, their code and their tests are gone). The widget still shows fewer when fewer fit, which is nearly always the case at 8; the text is never shrunk.
	- **Round: 1 or 2** on every preset (`RoundLook.trains`: two is "4m, 14", and what Next two starts on). With two lines each line has room for one train, and the arrival follows one train: the stepper keeps the 2 and one is drawn (`RoundLook.trainCount`, `trainsLimit`). It is never greyed. The note that said why is gone with the others; the explanation says it.
	- **Inline: 1 to 4** (`InlineLook.maxTrains`). Fewer show when the line has no room; the note that said how many fit now is gone, and the explanation says a train is dropped before text is cut.
- **Skip the next train** (every shape): each line starts from its second train, for a walk too long to catch the next one. A line down to its last train still shows it. Off by default.
- **Use compact text** (Rectangle, Inline; "Compact text" until 2026-12-02, and before that "Squeeze the text"): the one switch for fitting as many trains as the line holds. Clock times drop the hour where it repeats ("9:20 :40 :50"), waits lose their spaces ("20m,50,1h20m"), and on the Rectangle the letters sit closer. It reads on when either half is set (`WidgetStyle.isCompact`, `InlineLook.isCompact`), so a look saved with only shortened times draws as it did.

### Line Format

- **Number of lines to show** (first; 2026-12-02). The same `CountRow` as the trains: a stepper and a field that can be typed into. It keeps the grey note under its name.
	- **Rectangle: 1 to 3, on every preset and whatever else is set** (`WidgetStyle.lines`, drawn as `lineCount`; the owner, 2026-12-03). It replaces two ticks, "Show only my first line" and "Show a third line of trains". Each line is one your station has trains to, in the order under Lines preferred.
		- **The station row takes priority for the room it needs.** Three rows of trains fit only while the station row is hidden and the size is below Extra large (`hasRoomForThree`). With the station shown, a 3 draws 2; the stepper still reads 3, the 3 is kept, and the note under it says "Showing 2: the station takes a row." (or "…Extra large text has room for 2 rows."; `WidgetStyle.linesLimit`, `SettingNotes.lines`). Hide the station and the third line is there. Until 2026-12-03 the stepper itself stopped at 2 while the station was shown.
		- A look saved with the older ticks reads as 1 ("only my first line"), 3 ("a third line") or 2 (`WidgetStyle.init(from:)`, `SharedStore.widgetStyle`); the old keys are read once and not written again.
	- **Fill the room with more trains** (Rectangle; `WidgetStyle.fillsRoom`, on by default), a tick under the stepper at every number (it slid in only at 1 until 2026-12-03).
		- **On:** the one line carries on over the rows the other lines would have had, without repeating its name: "33rd 9:20, 9:40, 9:50" then "10:00, 10:10, 10:20", and a third row too when the station row is hidden (`Board.fillRows`). It names up to the Number of trains to show over all its rows (`Board.fillCap`), which is why that stepper goes to 8; at 8 every row holds as many as fit.
		- **Off:** the line stays on one row and keeps the cap, as "Show only my first line" did (`Board.singleLine`). My line starts this way, at Extra large.
		- **The text is the size chosen under Font Size either way.** Nothing grows the text by itself when the line is alone: "larger" is a choice of Font Size, which the tick's explanation says.
		- A look saved with "Show only my first line" reads with the tick off, so it draws as it did.
		- **Free rows are filled where a station has fewer lines than were asked for** (2026-12-03): the first line carries on over the rows the missing lines would have had, with as many trains as fit whatever the trains stepper says, while the tick is on (`Board.freeRows`, `fillRows`, `lineCap`). Off, every line stays on its one row. A station with one line and two asked for runs on over both rows, as before.
	- **Inline: 1 or 2** (`InlineLook.lines`; a tick, "Show two lines", until 2026-12-02). Two is the next train of two lines in the one row, the line the widget follows first: "33rd 4m · WTC 7m", or "33rd 9:20 · WTC 9:23" on clock times (never one of each). When both do not fit (the station in front takes room first), the line falls back to the followed line with as many trains as set, the 2 is kept and the note says so (`InlineFace.leading` marks the two-line form, which is not a count of trains). At a station with one line it changes nothing. The Two lines preset starts on 2.
	- **Round: 1 or 2, on every preset** (`RoundLook.lines`, drawn as `lineCount`; 2026-12-03, before that only the Two lines preset had two). Two is each line's name beside its next train, "33rd 4m" over "WTC 7m", the followed line first; they take both rows of the circle. **The station takes priority for the row it needs**: with it shown the circle draws one line, as it does with the arrival or the ride time shown; the stepper keeps the 2 and the note says "Showing 1: the station takes a row." (`RoundLook.linesLimit`). At a station with one line it draws the one-line face.
- **Which line** (Round, Inline; the "Trains toward" section until 2026-12-02): radio rows, **Use my first preferred line** ("Follow Lines preferred" until then: the first line your station has, in the order set in Settings) or one end of a line by name. At a station those trains do not leave from, it uses the first preferred line. Round and Inline each have their own (`roundLine`, `inlineLine`). It is not part of the look and does not count as an edit to a preset, but like the look it waits for Save and is undone by Cancel (`AppModel.savedRoundLine`, `savedInlineLine`). To, on Inline, is always the end of that line.

### Layout

- **Show the station from** (every shape; "Show the station" until 2026-12-02).
	- **Rectangle** (`WidgetStyle.showsHeader`): the [top row](#the-top-row). On by default. Turning it off raises the `hide-widget-header` guide first, because the last-updated time and the refresh tap are on that row and go with it. Off, two lines stand further apart (`lineSpacing`), Number of lines to show goes up to 3, and a warning sign about the station moves to the first line.
	- **Round** (`RoundLook.showsFrom`): the station's short code small above the number, the line under it; with the arrival shown the top reads "JSQ→33rd"; with it on the circle holds one line; Two lines and Big number start with it off.
	- **Inline** (`InlineLook.showsFrom`): "JSQ → 33rd", on by default; off, the line starts with the line's name and there is room for one more train.
- **Show a warning sign** (Inline; `InlineLook.showsIssueMark`, on by default; "Show the issue mark" until 2026-12-02): the [warning sign](#the-warning-sign) leads the line while there is something to warn of. Off, the line never carries a sign. Its explanation says it is usually invisible.
- **Show the line under the number** (Round; `RoundLook.lineBelow`, off by default; a row since 2026-12-03, what the Big number face was): nothing stands above the number, so it is as large as it goes, with the line's name under it. With the station shown the line is under the number already, and the note says so.
- **Show a background** (Round; `RoundLook.showsCircle`, on by default; "Show the circle" until the owner named it on 2026-12-02): off, the dim circle iOS draws behind the widget (`AccessoryWidgetBackground`) is left out and the text stands on the wallpaper **at the same size** (`RoundLook.fontSize`; it was drawn a tenth larger until the owner said no on 2026-12-03). The folded section then says "no background".
- **Show the station from is offered on every Round preset** (the owner, 2026-12-03; Two lines had no row until then). That morning Two lines set the station small above its two rows; the same evening the owner reversed it: the station takes the row, one line is drawn and the 2 is kept. Every row still shrinks to the circle before it is cut.

### Notes on each shape

- **Restore preset** is the last row under every shape's sections, described above.
- **Round:** every preset is one layout with different settings, so one becomes another when its settings are changed to match, and reads "Edited" until then. The large text always fits the circle: its size steps down with its length and it then shrinks to the width it has (`minimumScaleFactor`).
- **Inline** was called "One line" until 2026-11-29 (`InlineLook`, `InlinePreset`, `InlineFace`).
	- **Presets:** Default (every setting at its default: "JSQ → 33rd 9:20, 9:30"; first since 2026-12-04; Clock times, which drew the same, was removed that day, see [Round presets](#round-presets)), Arrival ("JSQ → 33rd 9:20 → 9:42"), Minutes ("JSQ → 33rd in 4 min, 14"), Packed (station off, compact, both lines with up to four trains each, then fewer, then the followed line alone: "33rd 9:20 :30 :40 :50 · WTC 9:23 :33 :43 :53"; one line only until 2026-12-10), Three trains (station off: "33rd 9:20, 9:30, 9:40"), Two lines ("33rd 4m · WTC 7m"; called "Both lines" until 2026-12-02, id `bothlines` unchanged), Ride time ("33rd in 4m→22m, 14") and Night owl ("JSQ → 33rd 9:20, 9:30 AM"), both added 2026-12-10. **Every two-line look tries both lines with as many trains each as it is set to, then fewer, before the followed line alone** (lines before trains, the owner, 2026-12-10). The examples are what each reads on the sample trains (`PresetTableTests.inlines`); ids, fields and every candidate line are in [Presets and settings](../shared/presets-and-settings.md#inline-presets).
	- **Trains are dropped before text is cut:** the view offers the line with fewer and fewer trains (`InlineFace.candidates`) and iOS draws the first that fits (`ViewThatFits`).
	- **Why a change can seem not to apply** (the owner's report on build 2, 2026-11-30). Every Inline edit is sent to the widget on Save and the timelines are reloaded; a test walks each option through that (`everyInlineEditIsSentToTheWidgetOnSave`). Nothing on the Rectangle is read by the Inline widget. What does happen: the line has little room, so raising the trains past what fits changes nothing you can see, and the warning sign shows only while there is an issue. Whether the real lock screen gives the line less room than the preview is still not checked.
	- **The preview is close, not exact.** See [Inline room](#inline-room).

All of this but the choice of line is part of the look (`WidgetStyle`, `RoundLook`, `InlineLook`), so it is saved with the preset in hand. A look saved before an option existed still reads, with that option at its default (`LookMigrationTests`).

### How a change is shown in the preview

A preview does not jump to the new look (`LookChange`, 2026-11-30; one set of timings for every shape, `PreviewMotion`, since 2026-12-02; quicker and with rows that slide since 2026-12-03):

1. If the change takes text away, the old look stays for about 0.4 s with what is going in red.
2. The new look arrives in 0.25 s (`PreviewMotion.duration`, which is `Theme.Motion.shortest`), with what it added in green.
3. After about 0.8 s the colors fade to the widget's own.

- **Rows slide** (the owner, 2026-12-03). A row that comes or goes is animated in place: the Rectangle's station row slides in from the top and its lines move down, a second or third line makes the block grow, and the Round's station slides in over the number.
- **Words slide too, on the Rectangle and Inline** (the owner said yes on 2026-12-03; built 2026-12-04). When a setting adds or removes a word or a part (AM and PM, min and hr, the arrival, the ride time, a train, compact text's hours and commas, the station on Inline, a warning sign), what is to its right slides to make room and the new part fades in; what leaves fades out where it stood. Clock times turning into minutes is the same thing: the name stays, the times fade out and the waits fade in.
	- **How:** in the previews each line is drawn as separate parts side by side (`LineParts.parts`: a time, a unit, AM or PM, an arrow, a comma, the name), and a part that is in the line before and after a change is the same view, so SwiftUI moves it. A part's identity is what it says and which of the line's parts saying the same it is ("9:20#0", ",#1").
	- **What fits is still decided by the widget's own text.** The preview keeps the widget's drawing underneath, unseen (`SlidingFit`): the `ViewThatFits` of whole lines chooses exactly as on the lock screen and says which candidate it chose, and the parts of that candidate are laid over it. So the fitting rules, the widget's size and `RectangleFitTests` are untouched, and the widgets themselves never draw parts (`slides` is `nil` there, and the code path is the one they always had).
	- **When a change makes a different number of trains fit**, the trains that stay keep their identity and slide, and the ones that leave fade out (`LinePartsTests.whenFewerTrainsFitTheOnesThatStayKeepTheirIdentity`).
	- **Parts take the room of the one text** (`PartsRowLayout`): measured alone, the parts of a line add up to one to six points more than the line as one text (each text is rounded up to a pixel, and commas no longer tuck in). The row is given the one text's width and each part gives back its share, so no part is more than a fraction of a point from where the widget draws it.
	- **The first attempt** (2026-12-03, `contentTransition(.interpolate)`) was taken back the same day: when a change picked another candidate of the `ViewThatFits`, the two were drawn over each other half way. The parts are one view whatever fits.
	- **Still a fade:** text so long that not even one train fits is shrunk by the widget's fallback and drawn as one text, as before; and a change of typeface, size or weight (below).
	- **Under Reduce Motion** the previews draw the one text, as the widgets do, and nothing moves.
- **A change of typeface, size or weight fades** one whole drawing into the next (`PreviewLook.styleKey` differs, `swapsOnChange`): Font, Font Size, Bold the stations, Bold the times. Every letter changes shape, so there is nothing to slide. Inline has none of these, so it never fades as a whole.
- **In the settings** rows no longer come and go with a setting (every row is always there since 2026-12-03); what still changes height (a note appearing under a row, a section folding) moves the rows below to make room. One row takes 0.25 s (`Theme.Motion.row`); a control that moves several asks for longer, and a preset, Cancel or Restore preset takes 0.5 s (see [Motion](../shared/ui.md#motion); since 2026-12-03, before that everything took 0.25 s). Ticks and radio marks fill in from their middle (`ChoiceRow`, `Theme.Motion.mark`).
- **A change that redraws the line has no red or green** (`PreviewLook.restyles`): font, size, Bold the stations, Bold the times, Use compact text and Round's background. Every word would light up and fight the change of shape. Compact text slides, without colors.

- What counts as changed is worked out word by word (`TextDiff.diff`: a time such as "9:20" or "7:16→7:35" is one word). The Rectangle colors words in its lines and the whole station row; Round colors the top, the number or the bottom (`RoundTint`); Inline colors words in its line.
- With Reduce Motion on, the new look is simply drawn, rows appear in place and marks swap.

## Inline room

`InlineRoom` (2026-12-02)

The real widget needs no measuring: it offers the line with fewer and fewer trains and iOS draws the first that fits. The in-app preview and the notes under Inline's rows do (the "The line has room for N now" note they first served is gone, see Train Format), and they used a fixed 320-point line, which had room for two trains where the owner's phone showed three. The arithmetic, with examples, is in [Widget rules](../shared/rules-widgets.md#the-room-for-a-preview).

- **The preview draws the line as the owner's lock screen does** (decided 2026-12-14, measured in the owner's three lock screen pictures of 2026-12-10 on the 440-point iPhone 17 Pro Max; the owner had seen the sign too large and the spacing off): the system font at regular weight, **22.5 points** (22 until then); **10.5 points** between the date and the widget's text (12); a leading sign at the **small** image scale, as tall as a capital, **4.5 points** before the text (`InlineSignLabelStyle`; it was drawn at the default scale, 24 by 21 points of ink where the lock screen's is 18 by 16, with the label's own gap); the line centred, and the text only as wide as what it draws (`AtMostWide`; until 2026-12-14 it took its whole room and stood in the middle of it, so the gap after the date looked 22 points wider than on the lock screen). Every value is in `InlineRoom.metrics(screenWidth:screenHeight:date:)`, by the screen's width. Checked against the owner's picture in a simulator picture, every word, the sign and both gaps within a pixel ([picture](../visuals/inline-2026-12-14/README.md)). How it was measured: [Widget rules](../shared/rules-widgets.md#the-room-for-a-preview).
- **The text's room is the phone's widest line less today's date and the gap** (decided 2026-12-15, the owner's C1a): each measured screen has a row in `LockScreenRoom.table` with its widest line above the clock (370.2 on 440 points down to 317.8 on the SE); the text gets that less the date as iOS writes it today, in the line's font, and 10.5 points, and a leading sign takes 27.5 of it. A screen with no row takes the nearest smaller one's. **Replaced** Apple's inline width for the screen and 281 on 440 (decided 2026-12-14), which offered 15 to about 35 points less than the lock screen gives. The numbers, measured in the simulators: [Lock screen metrics](../shared/lock-screen-metrics.md).
- **Where the line is placed:** the screen's width less 28 points each side (never under 200), date included; a leading warning sign is taken to cost 27.5 points of the text's room (`InlineRoom.symbolWidth`; 30 until 2026-12-14).
- **What it rested on before:** the owner's lock screen photo of 2026-11-29, from a 440-point-wide phone: the whole line 309 points long and centered, "Sun 29" 68 points wide, a 12-point gap.
- **The phone's text size changes nothing here.** The lock screen's date was not seen to follow it, and nothing documents that it does. `InlineRoom.fontSize(for:)` takes the text size and is the one place to change if it turns out to.
- **Not verified on a phone:** every row but the 440-point one was measured in iOS 27 simulators only (2026-12-15); screens with no row borrow the nearest smaller. On the [watchlist](../watchlist.md).

## The warning sign

`DelayLevel`, `WarningSign` (`Shared/Board.swift`), `Board.signs(for:showsStation:)`, `Issue.severity`, `IssueWording.bigWords` (decided 2026-12-02)

One sign in two weights, and nothing at all when everything is fine. It replaced the "?" and "!" written after a line's name ("33rd?", "33rd!") and the triangle that stood in the top row.

| | Symbol | When |
|---|---|---|
| **Small** | `exclamationmark.triangle`, the outline | The line is 10 to 29 minutes late. PATH's live feed has none of the line's trains ("No live trains"). PATH has posted an issue about the line or the station that is not a big one. A day whose schedule is a guess (not a major holiday) |
| **Big** | `exclamationmark.triangle.fill`, filled | The line is 30 minutes late or more. PATH's latest word on an issue says suspended or suspension, no service, not running, bypassing a station, single-tracking, or that a station is closed ("station is closed", "station closed", "station remains closed"; added 2026-12-04) |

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
- **Round, where the sign stands** (decided 2026-12-11; `RoundFace.signPlace`): in the small top row, in front of its text ("⚠ JSQ"), whenever there is a top row; alone at the top of the circle only when nothing stands there (two lines, a suspended line, a number with the line under it), with the text 6 points lower and the number one step smaller (`signClearance`, `valueSize`). Until then it was always laid over the top of the circle and was drawn on the letters of "JSQ" on Default and Clock time. `RoundSignPlaceTests` walks every preset.
- **Round:** one small sign, where the triangle was: the heavier of the line's and the station's (`RoundFace.sign`). On Two lines it is the heaviest of both lines. **A suspended line** is the filled sign, the line's name where the number would be, and "Suspended" small under it, shrunk to fit and never cut. It is the same on every preset, and the station gives up its row for it.
- **Inline:** the sign leads the line, after iOS's date, outline or filled (`InlineFace.symbol`). No word is added: " · delays" ended the line until 2026-12-02. A suspended line reads "JSQ → 33rd Suspended" behind the filled sign. With "Show a warning sign" off there is never a sign. **With two lines in the row, each line's sign stands in front of it** (the owner, 2026-12-10; one sign stood for both until then): the station's and the first line's lead the row, and the second line's own stands just before its name, "33rd 2:40 · ⚠ WTC 2:41" (`InlineFace.middleSymbol`, drawn inside the text by `InlineWidgetView`). A station sign that leads already says it for the second line, so it then carries none of its own. When the row falls back to the followed line alone, that line's own sign leads it (`fallbackSymbol`). How iOS draws a sign inside the inline text has not been seen on a phone.
- **Your own station closed** (the owner's rule, confirmed 2026-12-03): the filled sign stands left of "From" (on the first line with the station row hidden; at the top of the circle; leading the Inline line), and **every line keeps showing its times**: the owner wants to see what else they could take. Nothing reads "Suspended" for it. Until 2026-12-04 "closed" was not among the big words, so a station said to be closed got the outline sign; a closed elevator, entrance or stairway is still a small issue. (`StationAndLineIssueTests.withTheStationClosedEveryLineKeepsItsTimes`)
- **A stop further down a line** (the owner, 2026-12-11; `IssueEffect.answer(from:to:)`, which every surface asks: [Rules: issues](../shared/rules-issues.md#what-an-issue-does-and-to-whom)): an issue PATH places at a station that a line's trains call at after yours marks **that line's row**, and not "From". From Journal Square, single-tracking at Newport or at 14 St puts the outline sign on the 33rd row; the World Trade Center row has none, since those trains do not call there. A line's last stop closed ("33rd Street station is closed") is the same case: the filled sign on that line, which keeps its times. Until then such an issue showed nothing on the widget unless PATH's text also named the line code.
- **Each case has a unit test on all three shapes** (`StationAndLineIssueTests`): a station issue with the station row shown and hidden, a line's issue or its last stop closed, both at once, a whole line suspended, the station closed and a line suspended, every line suspended.
- **Known gap:** with every line suspended and the station row hidden, the Rectangle has no line left to carry the station's sign, and shows none.
- **VoiceOver** says the sign in words: "small issue or short delay", "big issue or long delay" (`DelayLevel.spoken`).

**Station or line?** PATH's alerts are free text with no field for where they apply. The widget reads the place from the wording the way the Issues tab does (`IssueMatcher.place`, moved to `Shared/` on 2026-12-02 so the widget can use it; `BoardPlan.apply(issues:)`):

- a **line** issue names a line code ("JSQ-33") that runs from your station to a destination shown; when PATH reports lines as delayed or suspended, those are the lines, and a line only said to be running normally is left out;
- a **station** issue names your station ("Journal Square", "JSQ", "Grove St"). **A station named only as a direction is not named**: "JSQ-bound track", "33 St-bound track", "WTC bound" say where a track leads (`IssueMatcher.withoutDirections`; fixed 2026-12-11, when PATH's "All service at Newport temporarily runs from JSQ-bound track" put the sign beside "From J Sq" on the owner's lock screen: [pictures](../visuals/owner-phone-2026-12-11/README.md));
- an issue that names **no line and no station** is taken to be about all of PATH, your station included, and shows at the station;
- an issue that names a station **down one of your lines** marks that line (above); one that only names **other lines, or stations none of your trains shown call at**, is not shown on the widget (it is on the Issues tab). Until 2026-12-02 any issue that named no line put the triangle in the top row, an elevator at another station included.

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
- The Trains tab puts a banner over the line's list ("Suspended" in red, "No live trains" in orange, `TrainBanners.status`) and greys the scheduled rows.

## The widgets themselves

Three entries in the widget gallery, in one bundle (`PathGlanceWidgets`):

- **"Next PATH trains"** (`PathBoard`): `accessoryRectangular` (lock screen). The home screen's medium size was offered until 2026-11-30 and never designed, so it is gone. One timeline entry a minute after each departure, so times drop off on their own, and one for every whole minute while it counts minutes. The refresh button reloads it; iOS ignores widget buttons while the phone is locked. Each line links to that line's list in the app (`AppLink`).
- **"Next PATH train"** (`PathRound`): `accessoryCircular`. While it counts minutes (the default) its timeline has an entry for every whole minute (see "Read late" below); on clock times, one a minute after each departure. Tapping it opens its line's list in the app. It is a second widget and not a third family of the first, so each keeps its own timeline.

- **"PATH trains inline"** (`PathInline`): `accessoryInline`. An entry per departure, or per minute when it counts minutes. Tapping it opens its line's list in the app.

All three read the same station, live times and issues (`WidgetPlanner.plan` in `Shared/`, moved out of the widget target on 2026-11-30 so it is tested; the widget only adds its own location fix). The timeline, frame by frame and shape by shape, is specified in [Widget rules](../shared/rules-widgets.md#the-planner-and-the-timeline).

### One look at PATH, shared

iOS rebuilds the three widgets at the same moment. They share one look at PATH's two feeds (`SharedFeed.look`): the first asks, the others wait for its answer, and the answer is kept in the App Group (`feed.json`) for two minutes so a widget rebuilt a moment later, or the app, reads it too. A failed look is kept as well, so it is not retried at once. Only the widget that made the look writes what it taught (which schedule today runs, the issue log); the others read. The app's Trains tab and Widget tab use the same look, at most 20 seconds old.

Each widget asks to be rebuilt every 30 minutes with live times on, every hour without. Apple grants each widget roughly 40 to 70 rebuilds a day, and the 20 minutes asked for before 2026-11-30 was 72. (`WidgetTimeline.reloadDate`)

### Read late

iOS often rebuilds a widget late, so a timeline has to stay true long after it was made (`WidgetTimeline.moments`):

- **The first two hours** have an entry for every change: a minute after every train's leaving (a train stays on the board for its minute of grace), and every whole minute for a widget counting minutes. Before 2026-11-30 a minute timeline stopped after 30 minutes and its last count stayed on the lock screen.
- **The next two hours** are marked stale: every shape writes clock times, which do not go wrong by being read late, and the Rectangle's top row says "Schedule".
- **The last entry** says "Open PathGlance to refresh" ("Open PathGlance" above the clock, "Open app" in the circle).
- A count drawn more than 45 minutes after the timeline was made is flagged as the schedule's alone (`Board.isEstimate`), since a rebuild was due and has not come. Nothing draws that flag since "~" went on 2026-12-02; it is kept for whatever replaces the mark.

### When live times cannot be read

The Rectangle's top row shows when PATH's live feed last answered, not when the widget was drawn. If it has not answered in 30 minutes the right of the row says "Schedule" where the time was. Round and Inline have no such row, and since 2026-12-02 they show nothing for it: the "~" they wrote before a wait ("~4", "in ~4, 24 min") was removed with every other "~". With live times switched off nothing is marked. (`Board.isEstimate`, `SharedFeed.Look.liveMissing`; built 2026-11-30.) **Open:** whether Round and Inline should say anything when live times cannot be read.

Before the app has ever downloaded a schedule, the Rectangle says "Open PathGlance to download the schedule", the line above the clock "Open PathGlance" and the circle "Open app".

## Settings sheet

Opened by the gear button (`SettingsSheet`). **The whole screen is written out in [Settings](settings.md)**: every row, its words, what it stores, what Restore defaults resets, and the location steps. This is the outline and the reasons. Groups, top to bottom:

- **Preferences** (was "Station"):
	- **From \<station\>**, with where it comes from and what the phone last found nearest on the line under it. Opens the station list.
	- **Location access**, with its state under it. A tap asks for the next step up: While Using, then Always. iOS asks each of those once, so after that, and when access is off, the tap opens the Settings app. With Always, or where location is restricted on the phone, the row says so and does nothing.
	- **Muted issues**, with the muted kinds under it. A tap opens the checks in place. (moved from the Widget tab 2026-11-27) Ticking one asks first with the same guide as an issue's own sheet (`AppModel.toggleMute`; it muted without asking until 2026-11-30).
- **Lines preferred** (was "Lines shown" on the Widget tab): a row per line with a round check, then a drag handle at the end of the row (`LinesPreferredRows`; the handle led the row until 2026-11-30). Starts folded. Dragging sets the order of the Trains tabs, the rectangle widget's rows and the round widget's first line; the check hides a line from all three and raises `hide-line`. It is one list in `AppModel` (`lineOrder`, `hiddenTargets`), stored in the App Group so the widgets read the same one. The order never adds a line to a widget: it only arranges the lines the station's rules give it. The standard order leaves every station exactly as it was. (2026-11-27) The drag's arithmetic (`ReorderDrag`) is in [Settings](settings.md#reordering-by-drag).
- **Schedule:** "Last updated" and "Schedule" (the schedule's name), and "Update schedule now". When more than one different schedule has been downloaded, they are listed below as **Earlier schedules** with the days each was in use; one alone is just the one already named. (2026-11-27)
	- One schedule is listed once. Builds 1 and 2 could file the same schedule again at every download, because PATH's page was read in no fixed order and the fingerprint followed that order. The trains are now put in one order before they are saved or fingerprinted (`Departure.inScheduleOrder`, `TimetableArchive.fingerprint`), and entries that hold the same trains are folded into one when Settings opens (`TimetableArchive.removeDuplicates`). (2026-11-30)
	- In a debug build a row opens in place to show what the schedule holds: per day type, each line's first and last train, how many run and the most in one hour (`ScheduleContentView`, `ScheduleSummary`).
- **Text size:** the app follows the phone's text size. Zero, "Phone size", is exactly that size; the slider moves it up to three steps either way from there, and "Reset to phone's text size" returns to it (`AppModel.textSize(system:offset:)`). It stops at the smallest and largest sizes the layouts are made for. The widgets have their own Size. (2026-11-27; zero was one step above the phone's size until 2026-11-29, so the app now draws one step smaller than the screens that were approved)
- **Learned day types:** which schedule PATH really ran on each day, worked out by the widget from live arrivals. Hidden until at least one day has been recorded. (2026-11-27) A day opens in place to show how far the live trains were from each schedule and, when it ran another schedule than the calendar gives it, how that one differs line by line: trains, first and last, most in an hour (`DayTypeText`, `ScheduleSummary.difference`). (2026-11-30)
- **Support the app:** Buy Me a Coffee, PayPal, Venmo, Cash App. Each opens outside the app; nothing is locked behind a tip. (decided 2026-11-23) The section shows in debug and TestFlight copies only (`AppInfo.showsSupport`, `AppInfo.distribution`): the App Store copy leaves the links to the website, since links to outside payment are only allowed on some storefronts. A TestFlight copy is told by the store it was issued by: StoreKit's `AppTransaction.shared` says sandbox for TestFlight, production for the App Store and xcode for a development run (`AppOrigin`, asked once at launch and kept; `AppInfo.distribution(isDebug:isSimulator:store:)` is the rule and is unit-tested). StoreKit answers a moment after launch, and may not answer at all; until it has, and whenever its answer cannot be verified, a release copy counts as the App Store's and the links stay hidden, so nothing disallowed can flash. No StoreKit configuration and no purchase is involved. Not yet seen on a TestFlight build. (2026-11-30; until 2026-12-03 it was read from the receipt's file name, "sandboxReceipt", which iOS 18 deprecated)
- **About:** Email the developer, Report a problem, Share the app, Help, Privacy policy, Welcome note, Widget legend, then one block of text with the version, the developer and the not-affiliated disclaimer (`AppInfo`).
- **Restore defaults:** always asks (`restore-defaults` guide, cannot be silenced), with three boxes for what to keep: "Keep favorite stops, line order and hidden lines", "Keep muted issues", "Keep lock screen presets". All start unticked each time. (2026-11-27; line order joined the first box 2026-11-29) What is reset, line by line: [Settings](settings.md#restore-defaults).

The groups come in that order in the sheet: Support the app stands above About, and Restore defaults is last.

The sheet has no subtitle under its title, and no row that is only text: what a row is set to sits on a second line under its title (`DetailRow`). (2026-11-27) The two exceptions are Schedule's "Last updated" and "Schedule", which are a label and a value with nothing to tap, and the version block that ends About.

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
- **The Rectangle's room on phones under 430 points wide** is taken to be the slot less the margins measured on the owner's phone (146 × 56 in a 160 × 72 slot; 145 × 57, a share, until 2026-12-14), until the widget has measured it on that phone itself. Not measured by anyone. The other choices of 2026-12-04 (asking iOS for the whole slot with `contentMarginsDisabled()`, or leaving the preview generous) were turned down by the owner in favor of drawing the real room.
- **Not seen on a real lock screen:** the round and inline widgets, three lines and the Large size have only been drawn in the app's preview.
