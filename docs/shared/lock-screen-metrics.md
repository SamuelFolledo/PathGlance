# Lock screen metrics

> **What:** what the lock screen really gives the three widgets on each phone, measured on 2026-12-15: the slots, the room inside them, and the line above the clock (its font, its gaps, its sign, and how wide it may run). **The previews size the lock screen's rooms from this table** (decided 2026-12-15, the owner's C1a, below): `LockScreenRoom.table` holds one row per screen measured, and the Inline text's room is the row's widest line less today's date and the gap. How the previews use it: [Widget rules › The room](rules-widgets.md#the-room) and [The room, for a preview](rules-widgets.md#the-room-for-a-preview). **Simulators are the source, not Xcode's widget previews** (decided 2026-12-15, the owner's A1b). · **Code:** `LockScreenRoom` (the table, `row`, `rectangleRoom`, `circleRoom`, `Row.inlineLine`), `InlineRoom` (`textRoom`), `RoomNote` (the widget's own note of its room) · **Tests:** `LockScreenRoomTests.eachMeasuredPhoneHasItsOwnRow` and `InlineRoomTests.eachPhoneOffersTheTextWhatItsLockScreenFits`, one case per phone. · **Pictures:** [visuals/lock-screen-2026-12-15](../visuals/lock-screen-2026-12-15/README.md).

## Summary

- **The line above the clock is the same on every phone:** the system font, regular, **22.5 points**, **10.5 points** after the date, the warning sign at the small scale (**18 × 16** points of ink) **4.5 points** before the text. Measured on nine screens, iPhone SE to iPad; every glyph within a pixel of the owner's iPhone 17 Pro Max pictures. It does not follow the phone's text size.
- **How far the line may run is not one rule.** The whole line, date included, is centred and stops at a width of its own on each phone (about 318 to 368 points of ink). The widget's text gets what the date leaves: a shorter date (German "Di. 15.") gave one more character than "Tue 15" on the same phone. Neither a fixed margin nor a fixed share of the screen fits every phone; the iPhone Air and the iPhone 11 differ by 6 points of screen and 10 points of line, the wrong way round.
- **Apple's published inline widths are far below what is drawn.** Without a sign the text holds about 18 to 35 points more than Apple's width for the screen (measured without a sign on the 440-point phone only; elsewhere the text room after a sign plus about 27). The 281 the previews use on the 440-point phone is 15 points short.
- **The Rectangle and Round rooms are the slot less a margin that grows with the slot**: 6 points in a 68-point slot, 7 in 72, 8 in 76 (Round and Rectangle alike, every side). Not a fixed point value and not a fixed share (8.8% to 10.5% of the slot's height).
- **Two of Apple's slot sizes are not what the simulator draws**: the 430- and 440-point phones have a **174 × 76** Rectangle slot (Apple's table: 172 × 76), and the iPhone 11 (414 × 896) a **170 × 76** one (Apple's table: 160 × 72).
- **The simulator matches the owner's phone** wherever both were measured (440 points: Rectangle 158 × 60, Round 60 × 60, the line's font, gaps and sign), so the simulator rows are taken as the phones'.
- **Xcode's widget previews were not used, and will not be**: simulators are the source (the owner, 2026-12-15, A1b). They also needed the owner to let the tool in (see "Not measured").
- **The previews use this table** (the owner, 2026-12-15, C1a): the measured slots and rooms per row, and for the Inline text the row's widest line less the day's date and the 10.5 gap, less 27.5 for a sign. A screen with no row takes the nearest smaller row, except that 428 to 430 points wide takes the 430 row (the owner's A-Q1b, 2026-12-15); the Inline text keeps the low end of what was measured (A-Q2a).

## How it was measured (2026-12-15)

- **Where:** simulators of iOS 27.0 (the owner's phone runs iOS 27.2.1), dark appearance, English (United States) unless said, the date "Tue Dec 15". One simulator per row, made for this and deleted after.
- **Rooms** (Rectangle, Round): the widget's own note of the size iOS laid its view out in (`RoomNote`, through the App Group), with a temporary hook that also logged every size and drew the room's outline; the hook was removed before anything was committed. Exact to the point (the iPhone Air and the iPad report fractions).
- **Slots:** in the lock screen editor, while the widget gallery is open, iOS draws each widget's slot as a darker rounded tile; its edges were found column by column in the screenshot, against the room's outline inside it. ±0.3 points (one pixel) on 3× screens, ±0.5 on 2×.
- **The line above the clock:** a temporary widget text of "33rd 1:59 " and ninety "i", with the warning sign in front, so that iOS cuts it in the run of i's and the cut says how wide the line may be to within one "i" (4.83 points). Every word's ink measured column by column in the lock screen screenshot and set against the system font's own glyphs at 22.5 points. "Text room" below is the width of the text after the sign that fits: the drawn text with its "…" fits, the same with one more "i" does not.
- **Text size:** `xcrun simctl ui <device> content_size` set to extra-small and to accessibility-extra-extra-extra-large, then the lock screen measured again.
- **The real phone:** the owner's iPhone 17 Pro Max, from Settings › Widget room (debug) (2026-12-14) and the owner's lock screen pictures of 2026-12-10 ([Widget rules](rules-widgets.md#the-room-for-a-preview)).

## The table

Sizes in points. "Text room" is for the text after a leading sign on a date of "Tue 15"; without the sign it is about 27 points more (measured once, on the 440-point phone). "Line" is the whole line's ink, date to "…", at its widest.

| Phones (screen, scale) | Rectangle slot | Rectangle room | Round slot | Round room | Margin (each side) | Inline font | Date to text | Sign, and gap after it | Text room after a sign | Line, at its widest | Follows text size? | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| iPhone 17 Pro Max, 16 Pro Max (440 × 956, 3×) | **174 × 76** (sim) | **158 × 60** (phone and sim) | **76** (sim) | **60** (phone and sim) | 8 | 22.5 regular (phone and sim) | 10.5 (phone and sim) | 18 × 16 at the small scale, 4.5 (phone and sim) | **268.5 to 269.7** (sim) | 367.3 to 368.5 | No (sim: extra-small and largest accessibility size; at the largest the sign's gap grew 0.7) | Apple lists no row for 440. Previews today: slot 172 × 76, text room 281 without a sign. With "Di. 15." the text gained one "i" and ended at the same place |
| iPhone 16 Plus, 15 Plus, 14 Pro Max (430 × 932, 3×) | **174 × 76** | 158 × 60 | 76 | 60 | 8 | 22.5 regular | 10.5 | 18 × 16, 4.5 | **259.6 to 264.4** | 363.7 to 368.5 | not tried | Apple: slot 172 × 76, inline 257 |
| iPhone Air (420 × 912, 3×) | 169 × 73.3 | **153 × 57.5** | 73.3 | **57.5** | 7.7 to 8 | 22.5 regular | 10.5 | 18 × 16, 4.5 | **249.9 to 254.8** | 343.0 to 347.8 | not tried | Fractional room: the Air seems to draw a slightly scaled-down 76-point layout. Apple lists no row for 420 |
| iPhone 11, XR (414 × 896, 2×) | **170 × 76** | **154 × 60** | 76 | 60 | 8 | 22.5 regular | 10.5 | 18 × 16, 4.5 | **249.9 to 254.8** | 353.0 to 357.8 | not tried | Apple: slot **160 × 72**, circle 76, inline 248 |
| iPhone 17 Pro, 17, 16 Pro (402 × 874, 3×) | 162 × 72 | **148 × 58** | 72 | **58** | 7 | 22.5 regular | 10.5 | 18 × 16, 4.5 | **239.8 to 240.3** | 339 to 340 | No (extra-small and largest accessibility size) | Apple lists no row for 402. Previews today: 146 × 56, a 56 circle, text room 234 without a sign. The iPhone 17 shares the screen and was not run |
| iPhone 17e, 16e (390 × 844, 3×) | 160 × 72 | **146 × 58** | 72 | **58** | 7 | 22.5 regular | 10.5 | 18 × 16, 4.5 | **230.6 to 235.4** | 333.7 to 338.5 | not tried | Apple: slot 160 × 72, inline 234 (the same for 393 × 852, not run) |
| iPhone 13 mini (375 × 812, 2.88×) | 157 × 72 | **143 × 58** | 72 | **58** | 7 | 22.5 regular | 10.5 | 18 × 16, 4.5 | **225.8 to 230.6** | 323.6 to 328.4 | not tried | Apple: slot 157 × 72, inline 225 |
| iPhone SE 3rd generation (375 × 667, 2×) | 153 × 68 | **141 × 56** | 68 | **56** | 6 | 22.5 regular | 10.5 | 18 × 16, 4.5 | **216.1 to 220.9** | 317.5 to 322.3 | not tried | Apple: slot 153 × 68, inline 225, more than the SE holds. Same width as the mini, 10 points less text |
| iPad (A16) (820 × 1180, 2×, upright) | 165.5 × 77 | **152 × 63** | 77 | **63** | 6.5 to 7 | 22.5 regular | 10.5 | 18 × 16, 4.5 | **264.4 to 269.2** | 367.5 to 372.3 | not tried | Room reported with rounding noise (152.00000000000003). The date alone is larger here (below). Landscape not run |

**The date line alone** (no Inline widget), "Tue Dec 15": 107.5 to 108 points of ink on every phone measured (iPhone Air, 17e, 16 Plus, 11, 13 mini, SE), where the system font at 22.5 regular draws 106.3, so 22.5 points within the measure's error; centred on the screen. On the iPad, 112 points of ink: about **23.5 points**. With a widget, iOS shortens it to "Tue 15" in the same font as the widget's text (62.0 points of ink on every phone; 62.1 at 22.5).

**What all nine share, to a pixel or two:** capitals 15.3 to 16.3 points high; "33" 24.0 to 24.7 points of ink (24.6 at 22.5 regular); 12.3 to 12.7 points of clear space between the date and the sign (12.7 to 13.0 on the owner's phone); 7.5 to 8.0 between the sign and the text (7.7 to 8.0 on the phone); the whole line centred within half a point.

## Points or a share? (the trend, per value)

- **Inline font, date gap, sign and its gap: fixed points.** 22.5, 10.5, 18 × 16 and 4.5 on screens from 375 to 820 points wide and at every text size tried. A share would have made them 15% smaller on the SE than on the 440-point phone; they are the same to a pixel.
- **Rectangle and Round margins: neither.** 6, 7 and 8 points: 6 / 68 = 8.8%, 7 / 72 = 9.7%, 8 / 76 = 10.5% of the slot's height, and the same points across the slot's width (6 / 153 = 3.9%, 8 / 174 = 4.6%). A fixed share would give one percentage; fixed points would give one number. They step with the slot: one point more for every 4 points of slot, (slot − 44) ÷ 4, which fits the three iPhone slot heights but not the iPad (77 → 8.25 by that rule, 6.5 to 7 measured).
- **Rectangle and Round slots: Apple's table where it holds, otherwise the phone's own.** 153 × 68, 157 × 72 and 160 × 72 match Apple. 174 × 76 (430 and 440) and 170 × 76 (414 × 896) do not; 162 × 72 (402) and 169 × 73.3 (420) have no row.
- **The line's widest: neither, and not even ordered by width.** Line ÷ screen: SE 0.85, mini 0.86 to 0.88, 17e 0.86, 17 Pro 0.84, iPhone 11 0.85 to 0.86, Air 0.82, 16 Plus 0.85 to 0.86, 440 0.835. Screen less line (both sides together): 53 to 57 (SE), 47 to 51 (mini), 52 to 56 (17e), 62 to 63 (17 Pro), 56 to 61 (11), 72 to 77 (Air), 62 to 66 (16 Plus), 71.5 to 72.7 (440). The two 375-point phones differ by 5 points of line; the 420-point Air holds 10 points less than the 414-point iPhone 11. So the limit is set by each phone's lock screen layout, not by a formula of the screen.
- **The widget's text room: the line's widest less the date.** On the 440-point phone, "Tue 15" (63.7 points wide) left 4 "i" after "2:40 " and "Di. 15." (58.6 wide) left 5, both ending at the same place on the screen: the text gained what the date gave up. Arithmetic on the 440 phone: line at its widest (in advance widths, ink plus about 2) 369.3 to 370.5, less "Tue 15" 63.7, less the gap 10.5, less the sign and its gap (about 26.6 to 27.5), is 268 to 270, the text room measured.
- **Against Apple's inline widths:** even after a sign, the text holds 3 to 7 points more than Apple's width on the 430- and 414-point phones, 1 to 6 more on the 375 × 812 one, 6 more on 402 (against the 393 row the previews borrow), 12 more on 440 (against the 430 row), about the same on 390, and 4 to 9 less on the SE. The previews give Apple's width to the text **without** a sign, so they offer 15 (440) to about 35 (402, 414, 430) points less than the lock screen holds. Apple's widths are not the widget's room on iOS 27.

## Not measured

- **Xcode's widget previews** (part A of the request). **Not to be used** (the owner, 2026-12-15, A1b: no Xcode previews; simulators are the source). The tool that renders them, Xcode's own MCP service, refused until the owner lets it in: Xcode showed "Allow 'client' to access Xcode?" and "Allow an unknown agent (client) to access PathGlance?", which only the owner may answer (the menu bar's Xcode MCP icon, or "Allow for 24 Hours" on those two prompts). The request expired unanswered. Not verified either way: whether a preview of an accessory widget shows the lock screen's margins, or the date iOS puts before the Inline line.
- **Bold Text**: there is no simulator switch for it; not tried.
- **Text size on phones other than 440 and 402.**
- **iOS 26.** One iPhone 17 Pro Max simulator of iOS 26.5 was started but its lock screen editor did not answer taps; every number above is iOS 27.0. The owner's phone (iOS 27.2.1) agrees with them.
- **393 × 852 phones (iPhone 16, 15), the iPhone 17 (402 × 874 like the 17 Pro), the 360-point screen, landscape, an iPad other than the A16, StandBy.**
- **The text room without a sign** on any phone but the 440-point one (294.5 to 305 there, with a German date).
- **Languages other than English**, except one German line on the 440-point phone.
- **How the date's width varies**: only "Tue 15" and "Di. 15." were seen; a longer date ("Wed 28") leaves the text less room by the same rule.

## In the code (2026-12-15)

`LockScreenRoom.table` is the table above less the iPad row (the app is iPhone only: on an iPad it runs at an iPhone's size). Each row keeps the screen, the Rectangle slot and room, the Round slot and circle, and the Inline text measured after a sign (the low end of the range, what was seen to fit). The widest line, `Row.inlineLine`, is that text plus the sign (27.5), the gap (10.5) and "Tue 15" in the font (63.7):

| Screen | Rectangle slot, room | Round slot, circle | Text after a sign ("Tue 15") | Widest line |
|---|---|---|---|---|
| 440 × 956 | 174 × 76, 158 × 60 | 76, 60 | 268.5 | 370.2 |
| 430 × 932 | 174 × 76, 158 × 60 | 76, 60 | 259.6 | 361.3 |
| 420 × 912 | 169 × 73.3, 153 × 57.5 | 73.3, 57.5 | 249.9 | 351.6 |
| 414 × 896 | 170 × 76, 154 × 60 | 76, 60 | 249.9 | 351.6 |
| 402 × 874 | 162 × 72, 148 × 58 | 72, 58 | 239.8 | 341.5 |
| 390 × 844 | 160 × 72, 146 × 58 | 72, 58 | 230.6 | 332.3 |
| 375 × 812 | 157 × 72, 143 × 58 | 72, 58 | 225.8 | 327.5 |
| 375 × 667 | 153 × 68, 141 × 56 | 68, 56 | 216.1 | 317.8 |

- **The nearest smaller row** for a screen not measured: the widest row no wider and, of those, the tallest no taller. 393 × 852 (iPhone 16, 15) → 390 × 844; anything smaller than the SE → the SE.
- **From 428 points wide, the 430 row** (decided 2026-12-15, the owner's A-Q1b; `LockScreenRoom.roundsUpFrom`, `LockScreenRoomTests.aScreenFrom428PointsTakesThe430RowNotTheNearestSmaller`): 428 × 926 (iPhone 14 Plus, 13 and 12 Pro Max) → 430 × 932 (174 × 76 → 158 × 60, a 76 → 60 circle, the 430 phone's Inline line), an exception to the nearest smaller. Until 2026-12-15 it took the iPhone Air's 420 × 912 (its fractional 153 × 57.5). Not verified: no 428-point screen was measured.
- **The Inline room keeps the low end** (decided 2026-12-15, the owner's A-Q2a): each row's Inline text is the low end of what was measured to fit after a sign, so a preview never shows a train the lock screen cuts, at the cost of sometimes one train fewer than the phone shows. No change.
- **Checked** in the simulator on 2026-12-15: the Widget tab's previews on three screens ([pictures](../visuals/lock-screen-2026-12-15/README.md#the-previews-from-the-table-2026-12-15)).

## Answered

- **C1. How should the previews size the Inline text and the Rectangle and Round rooms so they match the lock screen on every phone?** Asked 2026-12-15; **answered the same day: C1a, a table of what each phone was measured to give** (the pick). The other options were a share of the screen (off by up to 14 points on some phones) and keeping Apple's widths and the 440 phone's margins (15 to 35 points short for the Inline text).
- **A1. Xcode's widget previews or the simulators?** Answered 2026-12-15: **A1b, no Xcode previews; simulators are the source.**
