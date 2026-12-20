# Demo: recording the videos and pictures

> **What this is:** everything a session needs to record PathGlance's demo videos and pictures from the app itself, with no other context: what to show and in what order, how to start the app's demo mode, how to record the simulator and the phone, where the files go, what never to show, and what is still undecided (written 2026-12-18).
> **Code:** `PathGlance/Data/DemoMode.swift` (the launch arguments), `PathGlance/Data/DemoFeed.swift` (the sample data), `Shared/AppClock.swift` (the fixed clock), `PathGlance/App/DemoHooks.swift` (turning on its side, opening a sheet), `scripts/shots.sh` (every screen, pictured). Tests: `PathGlanceTests/DemoModeTests.swift`.
> **Decided:** [demo mode](../decisions/release.md#d-20261218-01), [pictures without asking](../decisions/release.md#d-20261218-02) (both 2026-12-18).

## Summary

- **Demo mode** is a Debug build launched with `-demo YES`: the clock stands at **Wednesday, December 16, 2026, 8:14 AM** (New York), the schedule, live trains and issues are **sample data in the repo**, nothing is fetched from PATH and nothing is stored. Every run looks the same, except "Go to date" (`-demoOpen date`), which stands at **today** at 8:14 AM so the calendar's two marks agree (below).
- **`scripts/shots.sh`** takes a picture of every screen worth showing, light and dark, upright and on its side, on an iPhone 17 Pro Max simulator (and a 402-point phone if asked). It is also step P0's picture tool for the move onto FolledoUI ([plan](folledoui-migration.md)).
- **The reels already have a plan**, on the design page (the owner's assistant keeps it, not this repo): R1 "Don't unlock", R3 "Make it yours", R5 "I built my own PATH app", and the landing demo L2. Their drawn animatics are version 2 in `marketing/PathGlance Demos/review/version2/`, waiting for the owner. This doc says how to film them from the real app.
- **The lock screen widgets cannot be put in demo mode**: they run in their own process and always draw PATH's live data and the phone's clock. Only the app, and its Widget tab's previews, follow demo mode.
- **The recording session writes its files to `marketing/PathGlance Demos/`** (its review folder for anything the owner has not approved). App work never writes there.

## Contents

- [What to show, and in what order](#what-to-show-and-in-what-order)
- [Starting demo mode](#starting-demo-mode)
- [The sample data](#the-sample-data)
- [Pictures: scripts/shots.sh](#pictures-scriptsshotssh)
- [Recording the simulator](#recording-the-simulator)
- [Recording the phone](#recording-the-phone)
- [Where the files go](#where-the-files-go)
- [What never to show](#what-never-to-show)
- [How it is kept out of a release](#how-it-is-kept-out-of-a-release)
- [Open questions](#open-questions)

## What to show, and in what order

The design page's "Demo storyboards" section (Dec 7–12) holds nine ideas; three are drawn as animatics, and their scenes are the shot lists below, in the words of each scene's purpose. Every reel is 9:16 (1080 × 1920), with a 4:5 cut for feeds; text stays out of the bottom fifth and the right edge; a text-to-speech narrator (Kokoro's "af_heart", decided Dec 8, MK2 and MK8), never the owner's voice; captions for every spoken line; only what the app does today; the end card has the icon, "Free beta", the link and "Developed by Samuel Folledo".

### R1 · "Don't unlock" (21 s, the hero reel)

1. A real phone coming up in a hand outside a station; the lock screen wakes with the widgets already on it. *Filmed on the phone, live.*
2. A push in on the Rectangle widget: the next trains from the nearest station.
3. Still pushed in: the clock turns a minute and the train that left drops off; no refresh. *Live, on the phone.*
4. The whole lock screen, a ring on each shape in turn: Rectangle, Round, Inline.
5. A tap on the WTC line: the app opens on that line; hold on the green live dot. *The app part can be the simulator: `-demo YES -demoTarget worldTradeCenter`.*
6. Version 2 added "Favorite stops": Christopher Street as a column in the middle of the train list (`trains-favorite`).
7. End card.

### R3 · "Make it yours" (17 s, screen recordings only)

1. Widget tab, Rectangle page, Default chosen, **Live off** so the sample trains show (`-startTab widget -sampleWidgetData YES`).
2. Swipe the preset strip; each card snaps and the dots follow.
3. Under Time format, tap "Minutes left": the preview's change shows red, then green.
4. Tap Round; the round presets come in. Version 2: Round Default → Two lines; Inline Two lines → Three trains.
5. Cancel and Save slide up; tap Save; cut to the real lock screen with the new look (filmed on the phone).
6. Version 2 added "The train list's looks": the header's look button, then each look (today Default, Timeline, Countdown, Cards).
7. End card.

### R5 · "I built my own PATH app" (32 s, approved as v4 on Dec 9)

1. Hands only: the old way, unlock, open an app, wait, scroll (drawn, never another company's app).
2. The lock screen with all three widgets.
3. No signal: the widget still lists the schedule (the schedule is saved on the phone).
4. **Issues, without the noise**: the Issues tab by line, a delay and an elevator notice shown muted (`-startTab issues`; the sample has both).
5. "No account. No ads. Nothing tracked. And it's free."
6. End card and the question "Which station do you ride from?"

### Stills (Instagram carousel, Dec 9; version 2 Dec 12)

Twelve stills, three per slide: the lock screen (the owner's own photos), the Trains tab ("Your favorite stop, right in the middle", "Every train from your station", "Every line from your station"), a train's stops ("Tap a train, see every stop", "Step through the trains", "Know exactly when you'll get there") and the Widget tab (Rectangle, Round, Inline). `scripts/shots.sh`'s `trains-favorite`, `trains-default`, `trains-stops` and `widget-*` are these screens.

### The other ideas (not drawn as animatics)

R2 "Underground" (the widget with no signal), R4 "It follows you" (a real ride, Always location), R6 "Is my train late?" (a late mark and an open issue, then the Issues tab: the sample's delay on Newark – World Trade Center is this scene, `trains-wtc-delay`), L1 a living lock screen and L2 "Try your station" for the landing page (a drawn lock screen in the browser with sample times, not footage).

## Starting demo mode

Demo mode is read from launch arguments, **in Debug builds only**. Pass them from Xcode (Product › Scheme › Edit Scheme › Run › Arguments), or from the command line:

```
xcrun simctl launch <udid> com.samuelfolledo.PathGlance -demo YES -skipWelcome YES -forgetChoices YES -startTab trains
```

| Argument | What it does |
|---|---|
| `-demo YES` | All of demo mode: the fixed clock at Wed Dec 16, 2026, 8:14 AM, the offline sample feed, Journal Square as the station |
| `-fixedNow 2026-12-16T18:05:00-05:00` | Another moment (ISO 8601), with or without `-demo` |
| `-clockRuns YES` | The clock moves on from that moment at the real pace, so times count down and trains drop off. **Use it for videos**; leave it off for pictures, which must not move |
| `-offlineFeed YES` | The sample feed alone, at the phone's own time |
| `-demoStation hoboken` | The station (`journalSquare`, `hoboken`, `newark`, `worldTradeCenter`, `thirtyThirdStreet`, `groveStreet`, `christopherStreet`…: `Station`'s raw values) |
| `-demoTarget worldTradeCenter` | The line the Trains tab opens on |
| `-demoFavorites christopherStreet` | Favorite stops, each a column in the train list (comma-separated) |
| `-demoShape round` | The shape the Widget tab opens on (`rectangle`, `round`, `inline`) |
| `-demoOpen stops` | Opens a sheet 1.5 s after launch: `stops` (the next train's stops), `issue` (the delay), `suspension`, `settings`, `date` ("Go to date"). **With `date` the demo's moment is today's date at 8:14 AM New York**, not Dec 16, unless `-fixedNow` names one (decided 2026-12-20, [below](#go-to-date-stands-at-today)) |
| `-forceLandscape YES` | Turns the app on its side; without it demo mode stands the app upright at launch, whatever the last launch left |

With them, the app's own arguments ([UI tests › Launch arguments](ui-tests.md#launch-arguments)): `-skipWelcome YES` (no welcome note), `-forgetChoices YES` (every screen on its default), `-startTab trains|issues|widget`, `-trainsLook plain|timeline|countdown|cards`, `-issuesAsList YES`, `-widgetPreviewLive YES` (the previews draw the demo's trains) or `-sampleWidgetData YES` (the previews draw the built-in sample: R3's "Live off"), `-resetWidgetLooks YES`, `-bannerDismissals none`, `-foldedSections "(settings-lines)"`.

**The status bar** shows the simulator's real time unless it is set: `xcrun simctl status_bar <udid> override --time 8:14 --dataNetwork wifi --wifiBars 3 --cellularBars 4 --batteryState charged --batteryLevel 100` (and `… status_bar <udid> clear` after). With `-clockRuns YES` the status bar does not move with the app's clock: keep a recording under a minute, or set `--time` to the minute it ends in.

## The sample data

All of it is made up in `DemoFeed`, on PATH's real lines and stations, and labelled as a sample where the app shows a source (Settings › Schedule reads **"Sample schedule"**). Nothing is stored: the phone's own schedule, issues and station are untouched and come back on the next normal launch.

| What | At 8:14 AM on Wednesday Dec 16 | Where it shows |
|---|---|---|
| **The schedule** | Every line both ways; weekday rush every 6 minutes (every 8 on Newark – World Trade Center), 12 midday, half-hourly overnight when Journal Square – 33rd Street runs by way of Hoboken; weekends run that combined service all day | the Trains tab, a train's stops, Settings › Schedule |
| **Live trains** | The next two trains each way at every station within 40 minutes, with the green live dot. From Journal Square: 33rd Street in 4 minutes (8:18, 8:24, …) | the first rows of every list, the widgets' previews with `-widgetPreviewLive YES` |
| **A delay** (`demo-delay`, "Signal Problem") | Newark – World Trade Center runs 4 minutes late; PATH's words say up to 10 | the WTC and NWK tabs from Journal Square show the times late (yellow) and the delay's banner (`trains-wtc-delay`); the Issues tab |
| **A suspended line** (`demo-suspended`) | Hoboken – World Trade Center is suspended both ways (a disabled train at Exchange Place); none of its trains is live | from Hoboken the WTC tab reads "Suspended" (`-demoStation hoboken -demoTarget worldTradeCenter`); the Issues tab |
| **Planned work** (`demo-planned`) | Exchange Place closed the coming weekend (Sat Dec 19 – Sun Dec 20), told a day ago | the Issues tab; not yet a closure, since its dates have not come |
| **An elevator notice** (`demo-elevator`) | Grove Street's street-to-mezzanine elevator out of service | the Issues tab, muted (struck bell) on a fresh install, where elevator notices start muted: R5's scene 4 |
| **An ended issue** (`demo-ended`) | A switch problem on Hoboken – 33rd Street yesterday | the archive |

From Journal Square, 33rd Street has no issue, so R1 and R3 can be filmed on a clean line; WTC carries the delay for R6. The Issues tab's badge counts 3 (the elevator notice is muted).

### "Go to date" stands at today

The system's date picker always rings the real today, and nothing in the app can move that ring. With the demo's Wednesday selected, the calendar showed two marked days (Dec 16 selected, Dec 18 ringed, in the 2026-12-18 baseline). So for that one scene the demo's moment is **today at the demo's 8:14 AM in New York** (`DemoMode.moment(opening:real:)`; the owner, 2026-12-20, D9 option 1; [decision](../decisions/release.md#d-20261220-01)): the selected day and the ringed today are the same day. The sample feed follows the clock, so its trains and issues are today's. `-fixedNow` still wins, for a picture that must not change. Unit test: `DemoModeTests.goToDateStandsAtTodayAtTheDemosTimeUnlessAMomentIsNamed`. Its picture changes each day it is taken: **leave `trains-date` out of the FolledoUI before-and-after comparison** ([plan](folledoui-migration.md#proving-it-looks-the-same)).

## Pictures: scripts/shots.sh

```
scripts/shots.sh [output folder] [--phones "iPhone 17 Pro Max,iPhone 17"] [--only trains-default,issues] \
    [--appearances light,dark] [--orientations portrait,landscape] [--no-build] [--clock-runs]
```

It builds a Debug app (into `~/Library/Caches/PathGlance/shots-build`), makes a simulator of its own per phone ("PathGlance Shots iPhone 17 Pro Max", kept between runs), sets the status bar to 8:14, and for each appearance and orientation launches every scene and takes a picture once two in a row are the same (at most 15 seconds). The output folder defaults to `~/Library/Caches/PathGlance/shots/<date-time>`, never the repo; pictures are full resolution, `<folder>/<phone>/<appearance>-<orientation>/<scene>.png`.

| Scene | What it is |
|---|---|
| `trains-default`, `trains-timeline`, `trains-countdown`, `trains-cards` | The Trains tab from Journal Square to 33rd Street in each look the owner keeps |
| `trains-favorite` | Christopher Street as a column in the middle of the list |
| `trains-wtc-delay` | The WTC tab: the delay's banner and the late times |
| `trains-hoboken-suspended` | From Hoboken, the WTC tab: "Suspended" |
| `trains-stops` | The next train's stops |
| `trains-date` | "Go to date", at today's date (8:14 AM): **its date changes with each run**, so it is left out of the FolledoUI before-and-after comparison |
| `issues`, `issues-list` | The Issues tab on its stops, and as a list |
| `issue-delay`, `issue-suspended` | An issue's sheet |
| `widget-rectangle`, `widget-round`, `widget-inline` | The Widget tab's three shapes, previews on the demo's trains |
| `widget-rectangle-sample` | The Rectangle with "Live" off: the built-in sample (R3) |
| `settings`, `settings-header` | Settings, and Settings with everything folded but Header |

**Builds from the command line must run outside a sandbox.** On 2026-12-18 an app built inside Claude Code's sandbox installed but would not start in the simulator ("OS_REASON_EXEC"); the same build made outside it ran.

**Two runs of the same build** gave the same bytes on four of six scenes compared; the other two differed only on the rim of a sheet's round glass close button, by a few levels of 255 (2026-12-18): the noise a before-and-after comparison must allow for. The whole run (76 pictures) took about 20 minutes on 2026-12-18, most of it waiting for the app to draw.

A small set of these, one per screen in light and dark, is kept as the baseline in [`docs/visuals/demo-baseline-2026-12-18/`](../visuals/demo-baseline-2026-12-18/).

## Recording the simulator

```
UDID=<the simulator's udid>          # xcrun simctl list devices | grep "PathGlance Shots"
xcrun simctl ui $UDID appearance dark
xcrun simctl status_bar $UDID override --time 8:14 --dataNetwork wifi --wifiBars 3 --cellularBars 4 --batteryState charged --batteryLevel 100
xcrun simctl launch --terminate-running-process $UDID com.samuelfolledo.PathGlance \
    -demo YES -clockRuns YES -skipWelcome YES -forgetChoices YES -startTab widget -sampleWidgetData YES
xcrun simctl io $UDID recordVideo --codec h264 --force ~/Desktop/R3-take1.mov   # Ctrl-C ends it
```

- The video is the screen at its own size (1320 × 2868 on the Pro Max), 60 fps at most; scale and crop to 1080 × 1920 when editing.
- **Nothing can be tapped from the command line.** Swipes and taps (R3's strip, Save) are made by hand in Simulator.app while the recording runs, or the scene is reached with `-demoOpen`, `-startTab`, `-demoShape` and a cut.
- Touches are not drawn in the video; add a dot in the edit if the reel needs one.
- The simulator's lock screen cannot be driven from here, and its widgets would draw the real clock: lock screen shots are filmed on the phone.

## Recording the phone

- **The app in demo mode:** run a Debug build from Xcode on the phone with the arguments in the scheme (`-demo YES -clockRuns YES -skipWelcome YES …`). Remove them from the scheme afterwards.
- **The lock screen:** the widgets always show PATH's live trains and the phone's own time, whatever the app is launched with. Film them live, at a time with trains (the version 2 reels were shot on Dec 12 at 7:20 and 7:32 AM), and keep every scene that shows a time on the same minute (the rule since v4: no time mismatches).
- **How:** Control Center › Screen Recording (the phone's own resolution, 1320 × 2868 on a Pro Max), or QuickTime on the Mac (File › New Movie Recording, the phone as camera) over a cable. A live shot of a hand holding the phone is a camera's job: outside a station entrance, no PATH logo in focus (MK4, the designer's pick, not decided).

## Where the files go

The owner's demo folder is `marketing/PathGlance Demos/` (another workstream's folder: **app work never writes there**; the recording session does):

- `marketing/PathGlance Demos/review/version<N>/`: everything not yet approved, under its plain name ("R1 - Don't unlock.mp4"), in a shape folder, 9x16 or 4x5, each with its images and thumbnails folders.
- `marketing/PathGlance Demos/old/version<N>/`: when the owner gives feedback, the reviewed file moves here as `<name>_v<N>` (N counts from 0), and the new one goes to the review folder. A reviewed file is never overwritten.
- `marketing/PathGlance Demos/final/version<N>/`: what the owner approved.
- Thumbnails are the size of their video, up to three as `<video name>_thumbnail1` to `3`; the picked one is `<video name>_thumbnail`.
- Keep `marketing/PathGlance Demos/README.txt` in step (what is in review, the version numbers).
- Raw takes and `scripts/shots.sh` output stay outside the repo (the scratch folder or `~/Library/Caches/PathGlance/`) until they are cut into a demo.

## What never to show

- **Settings' debug card**, "Widget room (debug)", exists in Debug builds only, which demo mode is: crop Settings above it. "Learned day types" shows only on a phone that has learned some; a fresh simulator has none.
- **"Sample schedule"** in Settings › Schedule, and the sample issues, as if they were PATH's. A sample issue on screen in an ad carries "Example" (the animatic's way) until the owner answers MK7.
- The welcome note, the loading screen's debug arguments, a simulator's frame or a Debug badge.
- **Anything the app does not do today**: no notifications, no home screen widgets, no Watch app.
- PATH's or the Port Authority's logo as branding; any claim of being official. The app is unofficial and not affiliated with PATH or the Port Authority.
- Another company's app (the old way is drawn).
- The owner's face or voice (hands only; the narrator is text-to-speech), and the owner's own location or saved stations if a real phone's screen shows them.

## How it is kept out of a release

- `AppModel` reads demo mode only inside `#if DEBUG`; `DemoFeed` and `DemoHooks` are compiled only in Debug. A Release build (TestFlight, the App Store) has no code that reads these arguments or holds the sample data.
- Riders cannot pass launch arguments to an app installed from TestFlight or the App Store at all.
- `AppClock.fixed` and `SharedFeed.standIn` stay `nil` unless demo mode sets them, so the release app and the widget extension always read the phone's clock and PATH.

## Open questions

- **MK7, sample issues in an ad**: wait for a real PATH issue (the designer's pick) · show the sample with "Example" on screen · cut the shot. Asked on the design page; not answered.
- **MK1, which reel first** (R1 the pick), **MK3, how the lock screen is filmed** (a real phone for the hook, screen recordings for close-ups, the pick), **MK4, where hands are filmed**, **MK5, the landing demo** (L2 the pick), **MK6, the landing demo's times** (made-up, labelled "Sample times", the pick): on the design page, not answered.
- **Version 2 of R1, R3 and R5** waits in `marketing/PathGlance Demos/review/version2/` for the owner (Dec 12).
- **R3 v2 names Compact and By hour** among the train list's looks; another session is removing Grouped, Compact and By hour (2026-12-18), so R3's looks scene must be filmed again with Default, Timeline, Countdown and Cards.
- **The status bar with a running clock** does not follow the app's minute (above).
