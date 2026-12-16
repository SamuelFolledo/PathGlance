# Lock screens of nine screens (2026-12-15)

Simulator pictures (iOS 27.0, dark appearance) cropped from the lock screens measured for [Lock screen metrics](../../shared/lock-screen-metrics.md), which owns every number. Not a phone: only the 440-point row was also seen on one.

For each screen:

- `…-inline.jpg`: the line above the clock with a temporary widget text, the warning sign and "33rd 1:59 " followed by a run of "i", cut by iOS with "…". How many "i" fit is the text's room.
- `…-slots.jpg`: the lock screen editor with the widget gallery open, where iOS draws each widget's slot as a darker tile; the thin white frame inside it is the room the widget's view was given (a temporary outline drawn by the widget for this measurement, removed afterwards).
- `…-date-alone.jpg` (some screens): the date line with no Inline widget.

| Screen | Pictures |
|---|---|
| iPhone 17 Pro Max, 440 × 956 | [inline](iphone-17-pro-max-440-inline.jpg) · [inline, German date](iphone-17-pro-max-440-inline-german.jpg) · [slots](iphone-17-pro-max-440-slots.jpg) |
| iPhone 16 Plus, 430 × 932 | [inline](iphone-16-plus-430-inline.jpg) · [slots](iphone-16-plus-430-slots.jpg) · [date alone](iphone-16-plus-430-date-alone.jpg) |
| iPhone Air, 420 × 912 | [inline](iphone-air-420-inline.jpg) · [slots](iphone-air-420-slots.jpg) · [date alone](iphone-air-420-date-alone.jpg) |
| iPhone 11, 414 × 896 | [inline](iphone-11-414-inline.jpg) · [slots](iphone-11-414-slots.jpg) |
| iPhone 17 Pro, 402 × 874 | [inline](iphone-17-pro-402-inline.jpg) · [slots](iphone-17-pro-402-slots.jpg) |
| iPhone 17e, 390 × 844 | [inline](iphone-17e-390-inline.jpg) · [slots](iphone-17e-390-slots.jpg) |
| iPhone 13 mini, 375 × 812 | [inline](iphone-13-mini-375x812-inline.jpg) · [slots](iphone-13-mini-375x812-slots.jpg) |
| iPhone SE (3rd generation), 375 × 667 | [inline](iphone-se-375x667-inline.jpg) · [slots](iphone-se-375x667-slots.jpg) · [date alone](iphone-se-375x667-date-alone.jpg) |
| iPad (A16), 820 × 1180 | [inline](ipad-a16-820-inline.jpg) · [slots](ipad-a16-820-slots.jpg) · [date alone](ipad-a16-820-date-alone.jpg) |

The 440-point inline picture shows an earlier text ("33rd 1:59 → 2:30, 2:40 " and "i"), and the German one the same text with the date "Di. 15."; both end at the same place on the screen.

## The previews from the table (2026-12-15)

The Widget tab's previews after the previews began to size the rooms from the table (`LockScreenRoom.table`, the owner's C1a), in iOS 26.5 simulators, dark, the sample trains (`-sampleWidgetData YES`), each shape's first preset. Taken with `xcrun simctl io … screenshot`, the top of the screen kept. Not a phone.

| Screen | Rectangle | Round | Inline |
|---|---|---|---|
| iPhone 17 Pro Max, 440 × 956 (slot 174 × 76, room 158 × 60) | [picture](previews-promax440-rectangle.jpg) | [picture](previews-promax440-round.jpg) | [picture](previews-promax440-inline.jpg) |
| iPhone 17 Pro, 402 × 874 (162 × 72, 148 × 58) | [picture](previews-pro402-rectangle.jpg) | [picture](previews-pro402-round.jpg) | [picture](previews-pro402-inline.jpg) |
| iPhone SE (3rd generation), 375 × 667 (153 × 68, 141 × 56) | [picture](previews-se375-rectangle.jpg) | [picture](previews-se375-round.jpg) | [picture](previews-se375-inline.jpg) |

What they show: every preview draws at its phone's size with nothing cut: three trains a line in the Rectangle's Default on all three, the Round's circle 60, 58 and 56 across, and the Inline line "Tue 15 JSQ → 33rd" with two trains. The Inline Default asks for two trains, so these pictures do not show the room's limit; the unit tests do (`InlineRoomTests.eachPhoneOffersTheTextWhatItsLockScreenFits`).
