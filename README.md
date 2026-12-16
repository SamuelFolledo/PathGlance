# PathGlance

An iPhone app and lock screen widget that show the next PATH trains from the nearest station.

Not made, endorsed or supported by PATH or the Port Authority.

```
From J Sq: 7:05 AM ↻
33rd? 7:16 :30 :50 8:00 :10
WTC 7:08 :14 :20 :26 :32
```

## How it works

- **Schedule**: the app reads the weekday, Saturday and Sunday schedules behind PATH's
  Schedules and Maps web pages (`WebTimetableImporter`) and reduces them to a compact
  `schedule.json` in the App Group container. It re-checks about once a day, in the
  background and on launch. This is not a documented API: if the page changes shape the
  import fails and the last good schedule stays in use. Every distinct schedule is kept
  (`TimetableArchive`).
- **Holidays**: PATH does not publish holiday schedules on those pages. `DayTypeLog`
  scores each day's live arrivals against the three schedules and switches to the one
  that clearly fits. Before a holiday has live data, the schedule that ran on the same
  holiday in an earlier year is used and flagged in the app.
- **Station**: nearest of the 13 stations. The widget reads its own location when allowed,
  and the app updates it in the background through station geofences ("Always" permission).
  You can also pin a station in the app.
- **Widget**: one timeline entry per departure, so times drop off on their own.
  It reloads every 20 minutes (60 with real-time off) and whenever the station changes.
  Each line is a link to that line's list of trains through the end of tomorrow. The
  refresh button reloads it; iOS ignores widget buttons while the phone is locked.
- **Real-time**: on each reload the first time or two per line is replaced with the
  Port Authority's live prediction. Later times are scheduled.
- **Delays**: `?` after a line label means its next live train is 5 to 9 minutes behind
  the schedule, `!` means 10 or more, or that an open PATH alert names the line as
  delayed or suspended. On a line running every few minutes a long delay can look like
  the next train on time, so the alert is the more reliable signal there.
- **Issues**: PATH's alert feed is read on each widget reload and when the app opens
  (`IssueLog`). Open issues show in the app; ended ones move to Archive with their start
  and end times. Any open alert other than an elevator notice puts a warning mark in the
  widget header.

## What each station shows

These are the defaults. Settings > Lines preferred puts them in your order and turns destinations off; a station left
with one line gives it both widget rows. When the same trains serve both destinations
they are listed once under a joint label such as `JSQ+HOB`.

| Station | Lines |
| --- | --- |
| Journal Square | 33rd, WTC |
| Grove St, Newport, Christopher, 9th, 14th, 23rd | 33rd, JSQ |
| 33rd Street | JSQ, HOB |
| World Trade Center | NWK |
| Hoboken | 33rd, WTC |
| Exchange Place | WTC, JSQ |
| Newark, Harrison | WTC |

When only one destination has trains, or the same trains serve both (Journal Square via
Hoboken at night), its times fill both lines. Edit `BoardRules` in `Shared/Board.swift` to change this.

## Lock screen sizes

What the lock screen gives the three widgets on each phone, measured in iOS 27 simulators on
2026-12-15 (the owner's iPhone 17 Pro Max agrees with its row). The in-app previews use this
table (`LockScreenRoom.table`); a screen with no row takes the nearest smaller one, except that
428 × 926 (and anything from 428 to 430 points wide) takes the 430 row. The Inline
text's room is the widest line less the day's date ("Tue 15" is 63.7) and 10.5 points; a
leading sign takes 27.5. Every number and how it was measured:
[`docs/shared/lock-screen-metrics.md`](docs/shared/lock-screen-metrics.md).

| Screen (points) | Phones | Rectangle slot → room | Round slot → circle | Inline widest line |
| --- | --- | --- | --- | --- |
| 440 × 956 | iPhone 17 Pro Max, 16 Pro Max | 174 × 76 → 158 × 60 | 76 → 60 | 370.2 |
| 430 × 932 | iPhone 16 Plus, 15 Plus, 14 Pro Max | 174 × 76 → 158 × 60 | 76 → 60 | 361.3 |
| 420 × 912 | iPhone Air | 169 × 73.3 → 153 × 57.5 | 73.3 → 57.5 | 351.6 |
| 414 × 896 | iPhone 11 | 170 × 76 → 154 × 60 | 76 → 60 | 351.6 |
| 402 × 874 | iPhone 17 Pro, 17, 16 Pro | 162 × 72 → 148 × 58 | 72 → 58 | 341.5 |
| 390 × 844 | iPhone 17e, 16e | 160 × 72 → 146 × 58 | 72 → 58 | 332.3 |
| 375 × 812 | iPhone 13 mini | 157 × 72 → 143 × 58 | 72 → 58 | 327.5 |
| 375 × 667 | iPhone SE (3rd generation) | 153 × 68 → 141 × 56 | 68 → 56 | 317.8 |

The Inline line is the system font, regular, 22.5 points on every phone and at every text
size, 10.5 points after the date; Apple's published inline widths and two of its slot sizes
are not what iOS 27 draws.

## Layout

- `PathGlance/` app (iOS 26). Three tabs: Trains (one list per destination with a column
  per favorite stop, a week back to two weeks ahead), Issues (current and archived) and
  Widget (the lock screen preview, presets and look, with Settings behind its menu button).
  - `App/` the entry point, the tab bar, the model, app facts and links
  - `Data/` the schedule import and archive, train lists, location
  - `DesignSystem/Tokens/` the one set of measurements and the brand colour (`Theme`)
  - `DesignSystem/UI/` what screens are built from: `Sheet/` (the in-tab sheet), `Popover/`
    (menus and the station list), `Alert/` (guides and their full-width buttons), `Rows/`
    (radio, check, fold, link and open rows, the press-and-hold info popover)
  - `Features/` one folder per tab
- `PathGlanceWidget/` widget extension
- `Shared/` compiled into both: stations, schedule queries, board rules, real-time feed,
  alerts and the issue log, day-type learning, widget fonts and links
- `PathGlanceTests/` unit tests. They run the real importer on a made-up schedule
  (`Fixture.swift`), so they need no network.
- `PathGlanceUITests/` UI tests that drive the app against PATH's live data.
- `Config/` entitlements and Info.plists
- `landing/` the website, and `scripts/` the release script
- `docs/` everything written down about the app

## Docs

Start at [`docs/README.md`](docs/README.md).

- How each screen behaves: [Trains](docs/app/trains.md) · [Issues](docs/app/issues.md) ·
  [Widget and Settings](docs/app/widget.md) · [Welcome note and guides](docs/app/welcome-and-guides.md)
- What screens share: [UI rules and pieces](docs/shared/ui.md) · [Where the data comes from](docs/shared/data.md)
- [Glossary](docs/glossary.md)
- How we work: [Releases](docs/process/releases.md) · [Tests](docs/process/ui-tests.md)
- [Pictures](docs/visuals/README.md): icons, header options, tab ideas, wireframes
- [What is left to do, and what is done](docs/todos.md) · [Decisions](docs/decisions/README.md) · [Ideas](docs/ideas.md)

## Tests

```
xcodebuild test -scheme PathGlance -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Add `-only-testing:PathGlanceTests` for the unit tests alone. Set
`TEST_RUNNER_SHOT_DIR=/some/folder` to keep a screenshot of each UI test step. More in
[`docs/process/ui-tests.md`](docs/process/ui-tests.md).

## Setup

Bundle IDs are `com.samuelfolledo.PathGlance` and `.Widget`, with App Group
`group.com.samuelfolledo.PathGlance`. If you change them, update both entitlements files
and `SharedStore.appGroup`.
