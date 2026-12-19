# Design tokens

> **Code:** `PathGlance/DesignSystem/Tokens/Theme.swift`, `ThemeViews.swift` · `PathGlance/Assets.xcassets` (`AccentColor`, `AppIcon`) · colours named where they are used: `IssueWords.swift` (`IssueKind.color`, `PathLines.color`), `LookDiff.swift` (`TextDiff.addedColor`, `removedColor`), `TrainsView.swift` (wait tones) · numbers that belong to one component live beside it (`SheetMetrics`, `HeaderFadeStyle`, `PageDotMetrics`, `StripMetrics`, `CountRow`) and are listed in [Components](components.md)

## Summary

- Every number and colour the app draws with, as tables, so a port can copy the values without reading Swift. [UI](ui.md) is the overview and says why; [Components](components.md) says how each part is built from these.
- One brand colour, PATH's logo blue, in two shades: `#0080B8` on light, `#0095D3` on dark. Everything else is a system colour, named here with its role and the value Apple publishes for it.
- Text is the system font (San Francisco) at the system's text styles. No custom font is in the app itself. (The lock screen widgets have their own fonts: see [Widget](../app/widget.md).)
- Spacing is a 4-point scale: 4, 8, 12, 16, 24. Corners are 22 (card), 28 (sheet), 14 (banner).
- An animation lasts 0.25 to 0.5 seconds by how much changes, and does not run with Reduce Motion on.
- Sizes are in points (1 point is 1 dp on Android and 1 CSS pixel on the web). Opacities are 0 to 1.

**About the system values.** A system colour or text style is whatever iOS draws; the app only names it. The hex values and point sizes below are the ones Apple has published since iOS 13 and that a port should use. **Not verified:** that iOS 26, which the app requires, draws exactly these; nothing was measured from a screenshot.

## Colours

### Brand

| Name in code | Light | Dark | Where |
|---|---|---|---|
| `AccentColor` (asset), `Theme.Colors.brand` | `#0080B8` | `#0095D3` | The app's tint: the chosen tab and the station button while its list is open (text, and a 15% wash behind), the underline of `UnderlineTabs` (3 points), filled check and radio marks, the prominent glass button (Save, a guide's confirming button), "Update schedule now", the slider and switches, `StationBadge`'s fill, the outline of the chosen preset card (2 points), the "Your station", "Your line" and "You" tags, the newest update's dot on an issue's rail, the elevator kind, the marked train row (20% fill, 70% outline 1.5 points) and its ring on the stops rail, the "Email the developer" and "Welcome note" symbols |

The [loading screen](../app/loading.md) is drawn in `Theme.Colors.brand` with white on it (the owner, 2026-12-08).

### PATH's lines

`PathLine.hex` (`Data/PathLine.swift`), drawn through `PathLine.color`. The colours PATH's own map gives its lines (the owner's figures, 2026-12-05; built 2026-12-11). They are the same in light and dark. They draw a line and nothing else: the Timeline look's rail and rings, a `trainDivider`'s two lines, the Issues tab's rail, rings and line tags. The app's accent (`Theme.Colors.brand`: selection, buttons, the mark) is not one of them and did not change.

| Line | Code | Colour | Against a light card (`#FFFFFF`) | Against a dark card (`#1C1C1E`) |
|---|---|---|---|---|
| Newark – World Trade Center | `NWK-WTC` | `#EF3941` red | 3.9 : 1 | 4.3 : 1 |
| Hoboken – World Trade Center | `HOB-WTC` | `#009E58` green | 3.5 : 1 | 4.9 : 1 |
| Journal Square – 33rd Street | `JSQ-33` | `#FDB827` yellow | **1.7 : 1** | 9.8 : 1 |
| Hoboken – 33rd Street | `HOB-33` | `#0082C6` blue | 4.2 : 1 | 4.1 : 1 |

- **A line or a ring wants 3 : 1** (WCAG's figure for graphics). All four pass on the dark card; on the light one **the yellow does not** (1.7 : 1). It is drawn all the same, at the owner's figure, 2 to 3 points thick and never alone: a ring, a dot or words stand with it. A deeper yellow for light mode is an open question ([Trains](../app/trains.md#open-questions)).
- **Small words want 4.5 : 1.** None of the four reaches it on white, so no words are set in a line's colour: a `trainDivider`'s words are primary, a `dayDivider`'s secondary (today's in the brand colour).
- The combined service by way of Hoboken is two of them, half and half (`SplitRail`, `SplitRing`), in the order [Rules: trains](rules-trains.md#the-colours-of-a-service) gives.
- Measured by `PathLineTests.howEachColourStandsOnALightAndADarkCard`.

Dark is the blue of PATH's logo; light is a little deeper so small blue text stays readable on white (decided 2026-11-23, see [UI](ui.md#colour)). The asset is sRGB, alpha 1. It is the target's global accent colour and is also set as the tint at the app's root (`MyApp`), so every system control already uses it. Never plain system blue, with one exception: PayPal's own blue on its row in Support the app.

### Surfaces

| System colour | Light | Dark | Where |
|---|---|---|---|
| `systemGroupedBackground` | `#F2F2F7` | `#000000` | The page behind all three tabs; the colour the [header fade](components.md#header-fade) is tinted with, and the solid header with Reduce Transparency on |
| `secondarySystemGroupedBackground` | `#FFFFFF` | `#1C1C1E` | `.card()`: every `FoldCard`, the Restore defaults button, the Trains list's card, issue cards; the middle of an empty marker on a rail |
| `secondarySystemBackground` | `#F2F2F7` | `#1C1C1E` | The card of a sheet and of a popup (`appSheet`) |
| `tertiarySystemFill` | `#767680` at 12% | `#767680` at 24% | A quiet `Tag`'s chip; the row being dragged in Lines preferred; the "Hidden" chips of the train list |
| `separator` | `#3C3C43` at 29% | `#545458` at 60% | The outline of a count's field (1 point); every hairline (`Divider`) under a row and under the tabs |
| `systemGray3` | `#C7C7CC` | `#48484A` | The stops rail's line and the dot of a stop already left ([Trains](../app/trains.md)) |
| black at 35% | same | same | The dim behind a sheet or popup |
| black at 25% | same | same | A sheet's shadow (blur radius 24, offset 4 points up) and a popup's (radius 24, 8 points down) |
| Liquid Glass, regular, nothing under it (`regularMaterial` under it only with Reduce Transparency) | system | system | The tab bar's pill and the station button: see [Components](components.md#tab-bar-and-station-button) |

### Text

SwiftUI's `primary`, `secondary`, `tertiary` and `quaternary` are levels of the label colour.

| Level | Light | Dark | Where |
|---|---|---|---|
| `primary` (`label`) | `#000000` | `#FFFFFF` | Titles, row labels, an unchosen tab's icon and name, the current page dot, every time in a train row |
| `secondary` (`secondaryLabel`) | `#3C3C43` at 60% | `#EBEBF5` at 60% | The second line under a row's title, an unselected underline tab's name, empty check and radio outlines, a guide's numbers, the sheet's grabber, a banner's time and X, a fold's chevron and folded value, the drag handle |
| `tertiary` (`tertiaryLabel`) | `#3C3C43` at 30% | `#EBEBF5` at 30% | Chevrons at the end of a row, an unstarred star, the page dots that are not current |
| `quaternary` | `#3C3C43` at 18% | `#EBEBF5` at 16% | The line of an issue's update rail |
| white | `#FFFFFF` | `#FFFFFF` | Text on a solid colour: the tab badge's count, `StationBadge`, the "!" in a `StatusDot`, the lines of an explanation's preview strip |

**Not verified:** the `quaternary` percentages; and that SwiftUI's hierarchical levels are exactly the UIKit label colours (they are drawn by the system from the primary colour and are very close).

### Meaning

All of these are the system's named colours. Light / dark as published.

| Colour | Light | Dark | What it means, and where |
|---|---|---|---|
| green | `#34C759` | `#30D158` | Live and on time: a train's live dot, the wait under a line's tab (`WaitTone.onTime`), the on-time chip of the train looks (text, on a 16% wash). "Good service" and a clear line on Issues. Added text in an explanation's preview and in a widget preview while a change is shown (`TextDiff.addedColor`). The Cash App row. |
| yellow | `#FFCC00` | `#FFD60A` | Live and late: the live dot, the tab's wait (`WaitTone.late`), a late time and its chip. The warning signs for late trains in the app and the panel that explains them (text, on a 14% wash; the quieter one at 70%). The delay kind. A starred favorite stop's star. The Buy Me a Coffee row. |
| orange | `#FF9500` | `#FF9F0A` | Needs a look, not broken: an Issues tab's count of open issues, the "Still open" tag, the planned-work kind, the Trains banners for "No live trains", the day note and an old schedule, a holiday's name and a day that ran another schedule under Learned day types, the Help row. |
| red | `#FF3B30` | `#FF453A` | Wrong or destructive: the tab bar's badge, the suspension kind and its banner, any big issue's banner and marker whatever its kind (`Issue.color`, 2026-12-11), the "!" dot of an issue counted on the badge, a destructive confirm button and menu row, "Restore defaults", a failed schedule check's message, removed text in a preview (struck through, `TextDiff.removedColor`), the Report a problem row. |
| gray | `#8E8E93` | `#8E8E93` | Neutral: the "notice" kind, an unknown line, the Widget legend (14% fill, 45% outline) and its row, the Privacy policy row, the dim circle behind a Round preview (see [Opacities](#opacities-that-carry-meaning)). |
| teal | `#30B0C7` | `#40C8E0` | The Share the app row's symbol only. |
| indigo | `#5856D6` | `#5E5CE6` | The Venmo row's symbol only. |
| blue | `#007AFF` | `#0A84FF` | The PayPal row's symbol only (PayPal's own colour, the one use of system blue). |

**Wait tones** (`TrainsBoard.WaitTone`, drawn in `TrainsView.tab`): `none` is `secondary`, `late` is yellow, `onTime` is green. On an unselected tab the wait keeps its hue but is drawn at 60% saturation and 60% opacity (`UnderlineTabs`).

**Issue kinds** (`IssueKind.color`): delay yellow, suspension red, planned work orange, elevator the brand colour, notice gray.

**Lines** (`PathLines.color`, which is `PathLine.color`): [PATH's own four colours](#paths-lines), above; a code the app does not know is gray. Until 2026-12-11 they were the system's red, orange and green and the brand colour.

**A banner** takes one colour from its item: its symbol at full strength, its background at 14%, its outline (1 point) at 45%.

**An explanation's preview strip** (`EffectPreview`) is a fixed stand-in for a lock screen, the same in light and dark: a top-to-bottom gradient from `rgb(0.10, 0.14, 0.28)` (`#1A2447`) to `rgb(0.04, 0.05, 0.12)` (`#0A0D1F`), white text.

**The lock screen widgets have no colour**: the lock screen draws them in one tone.

## Type

The app's own text is the system font at these text styles. Sizes are the published ones at the default text size ("Large"); each grows and shrinks with the text size in use.

| Style | Size at default | Weight as used | Where |
|---|---|---|---|
| `title2` | 22 | bold | Trains only: the big time at the head of a train's sheet, and the wait in the Countdown look ([Trains](../app/trains.md)) |
| `title3` | 20 | bold | A tab's title (`TabTitle`), a `FoldCard`'s title |
| `title3` | 20 | regular | Check and radio marks, a `LinkRow`'s symbol |
| `headline` | 17 | semibold | A sheet's and popup's title, an explanation's title, Save and Cancel |
| `body` | 17 | regular | Row labels, the count field (monospaced digits) |
| `body` | 17 | bold | An underline tab's name |
| `body` | 17 | semibold | A banner's symbol, the drag handle |
| `callout` | 16 | regular | A guide's points (its numbers semibold, monospaced digits), an explanation's tips |
| `subheadline` | 15 | bold | A banner's title, a `RoundButton`'s symbol |
| `subheadline` | 15 | semibold | "Earlier schedules", an archive row's label, a learned day's date, the version line |
| `footnote` | 13 | regular | The second line under a row's title, a sheet's subtitle, a banner's text, an underline tab's second line (monospaced digits), the support and disclaimer text |
| `footnote` | 13 | semibold | Chevrons at the end of a row, a popover menu's section title |
| `footnote` | 13 | bold | A fold's chevron |
| `caption` | 12 | regular | A banner's time (monospaced digits), an archive row's lines, a learned day's summary and details |
| `caption` | 12 | semibold | A `Tag`'s text |
| `caption` | 12 | bold | A banner's X, a day type's name in a stored schedule |
| `caption2` | 11 | medium | A tab's name in the tab bar |
| `caption2` | 11 | bold | The tab badge's count |
| `caption2` | 11 | semibold | A `Tag`'s symbol |

Fixed sizes, which do not follow the text size:

| Size | Weight, design | Where |
|---|---|---|
| 18 | regular | A tab's icon in the tab bar |
| 17 or 14 | bold, rounded | The station button's code: 17 for one or two characters ("33"), 14 for three ("JSQ") (`StationChoice.badgeFontSize`) |
| 0.4 or 0.3 of the badge's width | bold, rounded | `StationBadge`: 0.4 for up to two characters, 0.3 for three; may shrink to 60% |
| 15 | medium, monospaced digits | The lines of an explanation's preview strip; may shrink to 70% |
| 13 and 24 | regular | The small and large "A" at the ends of the Text size slider |
| 12 | heavy, rounded | The mark inside a `StatusDot` ("!") |

**Monospaced digits** (every digit the same width, so a number does not move as it changes) are used wherever a number counts or ticks: an underline tab's second line, a banner's time, the count field and its hidden sizer, a guide's point numbers, an explanation's preview.

**Shrinking.** Text that must stay on one line shrinks before it is cut: an underline tab to 70%, a tab bar name to 70%, a `WideButton` to 80%.

### The app's own text size

The app follows the phone's text size and lets Settings move it up to three steps either way (`AppModel.textSize(system:offset:)`, set on the root view in `ContentView`).

1. The scale is iOS's twelve sizes, in order: xSmall, small, medium, **large** (the default), xLarge, xxLarge, xxxLarge, accessibility1 to accessibility5.
2. The layouts are made for seven of them: **small to accessibility1**. The phone's own size is first held to that range.
3. The stored offset, a whole number from -3 to 3 (`textSizeOffset`, 0 on a fresh install), is added as steps along the scale, and the result is held to the same range again.

| Phone's size | Offset | The app draws at | Test |
|---|---|---|---|
| large | 0 | large | `PreferenceTests.swift`, `theAppFollowsThePhonesTextSize` |
| xxLarge | 0 | xxLarge | same |
| large | +2 | xxLarge | same |
| large | -1 | medium | same |
| accessibility5 | +3 | accessibility1 | `textSizeStaysWithinWhatTheLayoutsTake` |
| xSmall | -3 | small | same |

The body style at each of the seven sizes, as published: small 15, medium 16, large 17, xLarge 19, xxLarge 21, xxxLarge 23, accessibility1 28. A port without Dynamic Type can scale all text by body/17 (0.88, 0.94, 1, 1.12, 1.24, 1.35, 1.65). **Not verified:** that every style scales by exactly the body's ratio; on iOS each style has its own table.

The tab bar does not follow any of this: its buttons are fixed at the default size ("large"), so the bar keeps its height. The setting itself is in [Settings](../app/settings.md#text-size).

## Spacing

`Theme.Spacing`:

| Name | Points | Used for |
|---|---|---|
| `xs` | 4 | Inside the tab bar's pill and at its sides; around a menu's divider; the count field's top and bottom |
| `sm` | 8 | Between the station button and the pill; the gap above a full-height sheet; a tab title's top; under an open fold's rows; between Save and Cancel; between a count's name, field and stepper |
| `md` | 12 | Between the cards of a screen; a fold's title bar, above and below; between a row's parts; a banner's leading edge |
| `lg` | 16 | Under an issue update on its rail |
| `xl` | 24 | A popup's margin at each side of the screen; the room kept under a sheet's content, above the tab bar |
| `contentSide` | 16 | From the screen's edge to content, and from a card's edge to what is in it |
| `row` | 11 | Above and below a row's content |
| `top` | 12 | **The screen's one top padding** (`TopPadding`, 2026-12-13): measured from the top safe edge, or from the screen's top where nothing is kept clear there (a phone on its side), the same in every orientation. Over a full-screen page's first content that has no header (`top.content`). The paddings below near the top are shares of it, set in the theme, so a client sets the base and the shares |
| `headerTop` | 12 (`top` × 1) | Over a header's first row; the header container adds it (`glassHeader`), a header's own row brings none. Until 2026-12-13: 8 brought by the row itself, and on a phone on its side a fifth of the upright room (`HeaderTop`, removed) |
| `underHeader` | 14 (`top` × 7/6) | The one vertical padding between a header, a pinned bar or the tab bar and the first content, on every tab; the header fade is measured from it (2026-12-11; a share of `top` since 2026-12-13) |
| `hairline`, `xxs`, `nudge`, `badgeSide`, `tight`, `pillSide` | 1, 2, 3, 5, 6, 7 | Small paddings that were written in place until 2026-12-13: a badge's top and bottom, the tab bar's room under the pill and a live wait's capsule; a mark set level with its line; a badge's sides and a train slot's foot; a column name's and a count field's top and bottom, the tab bar's room over the pill; a live wait's sides |
| `tagSide`, `compactRow`, `popoverEnds`, `railIndent` | 9, 10, 22, 28 | A tag's sides; a menu row's, a banner's and a legend's top and bottom; an explanation's top and bottom in its popover; an Issues row's indent past its rail. (A fixed 80 under the Widget tab's last card was removed 2026-12-13: every page's bottom room is the top padding above whatever is highest at the bottom, `BottomRoom`.) |

**No padding is written as a number in a view** (2026-12-13): every `.padding` takes a `Theme` name. Still written where they are used: the spacings of stacks (2 between a title and the line under it, and between a tab's icon and name; 6 between a sheet's grabber and title, between a banner stack and its dots, between tags; 12 between a guide's points and its buttons), frame sizes, line widths, offsets of a badge, and 40 in a preview of `TrainLoader` (not shipped); 34 for a dependent row's inset (see [Components](components.md#dependent-rows)).

## Corners

| Name | Radius | Where |
|---|---|---|
| `Theme.Radius.card` | 22 | `.card()`: fold cards, the Restore defaults button |
| `Theme.Radius.sheet` | 28 | A sheet's two top corners; all four of a popup |
| `Theme.Radius.banner` | 14 | A banner and the Widget legend |
| (in place) | 12 | An explanation's preview strip; the late-train panel in a train's stops |
| (in place) | 10 | The row being dragged in Lines preferred |
| (in place) | 8 | The count field's outline (`CountRow.corner`) |
| capsule | half the height | The tab bar's pill, a chosen tab's wash, the tab badge, a `Tag`, the sheet's grabber |
| circle | | The station button, `RoundButton`, `StationBadge`, `StatusDot`, page dots |

## Sizes

| Name | Points | What |
|---|---|---|
| `Theme.Size.tabBar` | 54 | The height of the tab bar's pill and of its accessories (the station button, "Now"), and their least width |
| `Theme.Size.tabBarPill` | 250 | The pill's width (three tabs) |
| `Theme.Size.readableWidth` | 560 | The widest a sheet's card, and content that spans a page (a footer's buttons), may be (`ContentWidth`, 2026-12-13) |
| `Theme.Size.footerButton` | 40 | A pinned footer's buttons |
| `Theme.Size.roundButton` | 32 | A `RoundButton`'s symbol frame, and the least height of a tab's title row |
| `Theme.Size.dot` | 8 | A `StatusDot` with no mark; 18 with one |
| `PageDotMetrics.dot`, `spacing` | 6, 6 | A page dot and the gap between two |
| `CountRow.boxWidth` | 32 | The count field's outline, at least; the field takes touches 6 further out each side (44) |
| (in place) | 36 × 5 | A sheet's grabber |
| (in place) | 40 × 40 | The touch area of a banner's X |
| (in place) | 44 × 40 | The touch area of a star in the station list |
| (in place) | 40 × 44 | The drag handle in Lines preferred |
| (in place) | 288 | The width of an explanation popover's text |
| (in place) | 240 to 300 wide, at most 480 high | A popover menu |
| (in place) | 420 | A popup's greatest width |
| (in place) | 560 | A sheet's greatest width |
| (in place) | 44 | `StationBadge`'s default diameter |
| (in place) | 28 | The width kept for a `LinkRow`'s symbol; 24 for a banner's |
| (in place) | 30 at least | The height of a `WideButton`'s label; 40 for Save and Cancel |

The numbers of the sheet, the header fade, the page dots and the preset strip are with their components: [Sheet](components.md#sheet), [Header fade](components.md#header-fade), [Carousel and page dots](components.md#carousel-and-page-dots).

## Motion

Every animation is one of these (`Theme.Motion`). How long depends on how much changes: 0.25 s for one row or mark, 0.05 s more for each further row, never over 0.5 s (`duration(changes:)`).

| Token | Curve | Seconds | Used for |
|---|---|---|---|
| `mark` | ease out | 0.25 | A check or radio filling in; a tab's underline sliding to another tab; a tab bar accessory fading in and out with Reduce Motion; a preset strip's peeking cards fading as it scrolls; Cancel and Save fading in over the keypad |
| `row` | ease in and out | 0.25 | One row moving: a tab bar accessory ("Now") sliding in from its edge or from behind the bar and out; a line dragged in Lines preferred taking its new place and settling when dropped; a count row scrolled into view while typed into; any change to a widget's look that did not ask for longer |
| `rows(n)` | ease in and out | 0.25 + 0.05 × (n − 1), at most 0.5 | A known number of rows. One use: `rows(2)` = 0.30 for the screen reader's Move up and Move down in Lines preferred |
| `several` | ease in and out | 0.35 (`rows(3)`) | Several rows, number not known: hiding or showing a column of the train list, the legend closing, a stored schedule or a learned day opening in place, the station title giving way to the date |
| `section` | ease in and out | 0.5 | A `FoldCard` folding or unfolding; Muted issues opening in place; a whole look changing (a preset chosen, Cancel, Restore preset) |
| `sheet` | spring "snappy" | 0.3 | A sheet or popup arriving, leaving, and settling after a drag; a pinned footer's Cancel and Save sliding in (Widget and Trains) |
| `content` | spring "smooth" | 0.35 | Content swapped in place: the next train's stops, a banner leaving its stack, the Issues tab's two views, the Live switch |
| `page` | spring "snappy" | 0.35 | A sideways turn to another page after a tap on its tab; a preset strip scrolling to a tapped card or dot |
| `scroll` | spring "smooth" | 0.45 | A list carried to another place: back to now, back to the top after a second tap on the tab |
| `shake` | linear | 0.4 | The shake of a column that cannot be hidden: 5 points each way, three swings there and back (`ShakeMath`: offset = 5 × sin(shakes × 6π)) |

- **"Snappy" and "smooth"** are SwiftUI's named springs. Smooth has no overshoot; snappy has a slight one. A port can use a critically damped spring (or ease out) of the same length for smooth, and a spring with a small bounce (about 0.15) for snappy. **Not verified:** the exact bounce SwiftUI uses.
- **A mark fills in from its middle**: the filled symbol grows from 40% of its size to full while fading in, and the empty outline fades out; emptying is the reverse.
- **A sheet** slides up from the bottom edge while fading in; a popup grows from 92% of its size while fading in. The dim fades.
- **The widget previews** have their own timings (`PreviewMotion`), built on the 0.25: see [Widget](../app/widget.md#how-a-change-is-shown-in-the-preview).
- **Examples in tests** (`HeaderFadeTests.swift`, suite "Animation durations"): one change 0.25, two 0.30, three 0.35, six or more 0.5; zero or a negative count is taken as one; more changes never take less.

### Reduce Motion

With the system's Reduce Motion on, **none of these run: the change is made at once.** Changes made in code go through `withMotion` (the animation is dropped when Reduce Motion is on); animations attached to a view check the same setting. A port should do the same from its platform's reduced-motion setting (`prefers-reduced-motion` on the web, the animator duration scale or "Remove animations" on Android).

No exception is left: Cancel and Save over the keypad, once the one fade Reduce Motion did not switch off, are the pinned footer's and check it (2026-12-11).

## Opacities that carry meaning

| Value | Where | Says |
|---|---|---|
| 0.4 | A preset card that only peeks in at a strip's edge (`StripMetrics.opacity`) | Not whole on screen; a tap brings it in |
| 0.35 / 0.15 | The grey circle behind a Round preview (`StripMetrics.circleOpacity`) | 0.35: the dim circle iOS draws, "Show a background" on. 0.15: off, thinned but never gone, so the eye sees where the widget ends |
| 0.15 | The brand colour behind the chosen tab and the open station button | Chosen |
| 0.6 (and 60% saturation) | The wait under an unselected line tab | The same colour, quieter |
| 0.2, 0.7 | The brand colour behind the marked train row, and its outline (`TrainRows.chosenTint`) | The train whose stops were opened last |
| 0.14, 0.45 | A banner's colour over its solid surface, and its outline (`BannerSurface.tint`, `.border`; the surface itself is opaque, `.base` 1, since 2026-12-12) | A notice |
| 0.16 | A strong `Tag`'s fill, in its own colour; the on-time and late chips | A coloured label |
| 0.35 | The black dim behind a sheet | Everything behind waits |
| 0.75 of Apple's (the slider runs 0.5 to 1.5) | The custom header fade's softness, **a share of Apple's soft edge at every height**, its blur and its dimming (decided 2026-12-15): **the theme's** (`Theme.Header.softness`), which PathGlance leaves at FolledoUI's default, `HeaderBlur.packageDefault`, 75%. A rider can move it in Settings › Header (`AppModel.headerSoftness`). Earlier on 2026-12-15 0.15 and from 2026-12-14 0.20, on the scale of one blur at every height where 0.20 was Apple's look |
| 0 to 0.2 to 0.5 | The page's colour over the header fade: lower edge, where the ramp ends, top of the screen (`HeaderFadeStyle`) | See [Header fade](components.md#header-fade) |
| 0 | A tab that is not showing; the tab bar while a count is typed | Kept alive and in place, unseen and untouchable |

## Haptics

Four places, no more:

| When | Kind | iOS call |
|---|---|---|
| A press and hold opens an explanation (`infoPopover`), 0.35 s hold plus 0.08 s | Impact, medium | `UIImpactFeedbackGenerator(.medium)` |
| A typed count was changed for you: a number over the most became the most, a zero was refused, or the number kept when typing ended was not the one in the field (`CountRow.saysItChanged`) | Notification, warning | `UINotificationFeedbackGenerator`, `.warning` |
| The order in Lines preferred changes, each time a dragged row passes another (and once for Move up or Move down) | Selection | `sensoryFeedback(.selection)` |
| A column of the train list cannot be hidden, with the shake ([Trains](../app/trains.md)) | Notification, error | `UINotificationFeedbackGenerator`, `.error` |

Android equivalents: long-press feedback for the first, a reject or double-tick for the warning and error, a segment tick for the selection. The web has no reliable haptics; nothing depends on them.

## Symbols

Every icon is an SF Symbol, drawn by the system in the text's colour unless a colour is given. A port needs an equivalent of each.

### Shell and shared components

| Symbol | Where | Meaning |
|---|---|---|
| `tram.fill` | Tab bar | Trains tab |
| `exclamationmark.triangle.fill` | Tab bar; the widgets' big warning sign (`WarningSign.big`) | Issues tab; something is seriously wrong |
| `exclamationmark.triangle` | The widgets' small warning sign (`WarningSign.small`) | Something is a little wrong |
| `rectangle.on.rectangle` | Tab bar | Widget tab |
| `rectangle.grid.1x2` | Round button at the top right of Trains and Issues (`HeaderSymbol.look`) | Change how this tab looks |
| `gearshape` | Round button at the top right of Widget (`HeaderSymbol.settings`) | Settings |
| `xmark` | A sheet's round button; a banner's and the legend's corner | Close; put away |
| `chevron.right` | End of a row | Opens something |
| `chevron.down` | A `FoldCard`'s title (turned 90° left when folded); a row opened in place | Open; folds |
| `chevron.up.chevron.down` | The From row in Settings | Opens a list of choices |
| `arrow.up.right` | End of a `LinkRow`; "Turn on location in Settings" | Leaves the app |
| `circle` | Empty radio, empty round check | Not chosen |
| `largecircle.fill.circle` | Filled radio | The one chosen |
| `checkmark.circle.fill` | Filled round check; "Good service" on Issues | On; all clear |
| `square`, `checkmark.square.fill` | The square check in a guide | Off, on |
| `line.3.horizontal` | End of a row in Lines preferred | Drag to reorder |
| `star`, `star.fill` | A station's row in the station list | Not a favorite stop, a favorite stop (yellow) |
| `star.slash` | "Clear favorite stops"; "Unfavorite" in a train's menu | Remove favorites |
| `location` | "Use my location" in the station list | Ask for location |
| `arrow.uturn.backward` | A slider's reset row ("Reset to default", "Reset to phone's text size") | Put back |

### Settings

| Symbol | Colour | Row |
|---|---|---|
| `cup.and.saucer.fill` | yellow | Buy Me a Coffee |
| `p.circle.fill` | blue | PayPal |
| `v.circle.fill` | indigo | Venmo |
| `dollarsign.circle.fill` | green | Cash App |
| `envelope.fill` | brand | Email the developer |
| `ladybug.fill` | red | Report a problem |
| `square.and.arrow.up.fill` | teal | Share the app |
| `questionmark.circle.fill` | orange | Help |
| `hand.raised.fill` | gray | Privacy policy |
| `hand.wave.fill` | brand | Welcome note |
| `list.bullet.rectangle.fill` | gray | Widget legend |
| `hourglass` | | Delays (issue kind) |
| `xmark.octagon.fill` | | Suspensions (issue kind); the Suspended banner |
| `wrench.and.screwdriver.fill` | | Planned work (issue kind) |
| `figure.stairs` | | Elevator and escalator notices (issue kind) |
| `megaphone.fill` | | Notices (issue kind) |

### In the tabs

Listed so the set is complete; what each does is in its tab's doc.

| Symbol | Where |
|---|---|
| `clock.arrow.circlepath` | "Back to now" in the calendar popup |
| `chevron.left`, `chevron.right` | Earlier train, later train in a train's sheet |
| `clock` | Show or hide AM and PM, in a train's menu |
| `list.bullet` | "Show every stop" |
| `eye`, `eye.slash` | Show hidden columns; hide a column, "Hidden" |
| `envelope` | "Report a wrong time" |
| `antenna.radiowaves.left.and.right.slash` | The "No live trains" banner |
| `calendar.badge.exclamationmark` | The day note banner |
| `clock.badge.exclamationmark` | The old-schedule banner |
| `bell.slash.fill`, `bell.fill` | Muted; "Mute issues like this", "Unmute…" |
| `archivebox` | "Nothing archived yet" |
| `arrow.counterclockwise` | "Restore preset" |
| `arrow.clockwise` | The refresh mark on the Rectangle widget's top row and in the legend |
| `arrow.right`, `arrow.up` | Legend entries (arrival, station above the number) |

## App icon

Three images of 1024 × 1024 in `PathGlance/Assets.xcassets/AppIcon.appiconset`, one for each appearance iOS 18 and later asks for (built 2026-12-18, the owner: go ahead, and may change their mind; until then there was one image and iOS made its own dark and tinted icons):

| File | Appearance (`Contents.json`) | What it is |
|---|---|---|
| `AppIcon-1024.png` | any (light) | The design called G5, eyes peeking over the silver with a blue arrow below (decided 2026-11-26). Opaque |
| `AppIcon-1024-dark.png` | `luminosity: dark` | G5's shapes with no sky, on a clear ground that iOS fills with its dark gradient: the eyes `#EEF1F6` with pupils `#0A0E1C`, the edge the eyes peek over `#3D7CF0`, the panel graphite `#3A3E47` to `#23262C` from top to bottom, the arrow `#5B9BFF`. The navy edge and the dark-blue arrow of G5 would vanish on black, so both are a lighter PATH blue |
| `AppIcon-1024-tinted.png` | `luminosity: tinted` | The same shapes in greys on a clear ground, for iOS to turn into the rider's tint by their lightness: the eyes and the arrow nearly white (96%, 98%), the pupils black, the edge 78%, the panel 36% to 22% so the arrow stands out |

The dark and tinted images are G5 redrawn in Core Graphics from its measured shapes (the eyes' circles, the pupils and their glints, the edge at 464 to 480 points, the rounded arrow), not cut from the PNG, so their edges are clean on a clear ground. Side by side: [`visuals/app-icon-2026-12-18/variants.png`](../visuals/app-icon-2026-12-18/variants.png). Not seen on a phone's Home Screen ([watchlist](../watchlist.md)). A port needs its platform's sizes cut from the same art (an adaptive icon on Android, favicons and a web app icon on the web).

The asset catalog holds nothing else beyond `AccentColor`: no other image.
