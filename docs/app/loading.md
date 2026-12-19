# Loading screen

> **Code:** `FirstLoad` (`PathGlance/App/FirstLoad.swift`: when it shows, what counts as a usable schedule, its words, the launch argument) · `FirstLoadScreen` (`FirstLoadScreen.swift`: the app's name, words, colour and tabs) · `LoadingScreen`, `LoadingTab`, `LoadingCredit`, `LoadingLayout`, `TrainLoader`, `TrainShape`, `TrainRun`, `TrainFigure` (`PathGlance/DesignSystem/UI/Loading/`) · shown from `ContentView` · state: `AppModel.startsWithLoadingScreen`, `firstLoadEndedAt` · tested: `LoadingScreenTests.swift`

## Summary

- **When:** when the app opens with no usable schedule on the phone (`FirstLoad.isUsable`): a fresh install, a lost schedule file, a schedule from an older build (without ride times), or one not checked for more than three days (`AppModel.oldSchedule`, when the Trains tab starts to warn; a schedule dated ahead of the clock counts as old). Its wait ends when a usable schedule arrives or the first download from PATH ends without one; with an old schedule on the phone it also ends after **8 seconds** at the most (`FirstLoad.longestWaitWithOldSchedule`), and the old schedule shows with its warning while the download goes on. Then its train leaves the screen and the screen fades away. After a failure with nothing on the phone the Trains tab shows what it shows without a schedule. A schedule checked within three days is shown at once, even when it is due its daily download. Only when the app starts, not on coming back from the background. (first install only, 2026-12-08; the owner added an unusable schedule later that day)
- **Credit:** the maker's credit sits small and centred at the very bottom, under the track, the way splash screens credit their maker (Instagram, WhatsApp and Messenger's "from Meta"): "Developed by" faded over "Samuel Folledo". The owner asked for it under the name at its trailing end, then for whatever common practice does (2026-12-08).
- **Text size:** every word is 75% larger than the text style it started from (the owner, 2026-12-08: "increase all of the font size by 75% more"; `LoadingLayout.textScale`). The name, the words and the credit follow the phone's text size from there (`@ScaledMetric`); the tabs do not.
- **A phone on its side:** a screen less than 568 points high (every iPhone held sideways) cannot hold the words 75% larger: the credit ran off the bottom. There every size, the tabs' and their symbols' included, is its text style's own (`LoadingLayout.sizeFactor`, 1 ÷ 1.75); the layout is otherwise the same. iOS's launch screen does the same with the phone on its side (compact height variations in `LaunchScreen.storyboard`). (2026-12-12)
- **Look:** the owner's pick **E** from the design page (2026-12-08; the page's question LS4, among its 100 drawn loading screens): picture 83's blue screen, in the app's accent colour (`Theme.Colors.brand`: `#0080B8` light, `#0095D3` dark; the owner, 2026-12-08, in place of 83's `#0082C6`) with white words; the app's name about a fifth of the way down; "Waiting to hear from PATH." on one bold line with the independence line under it, halfway between the name and the bottom; at the bottom the three tabs as in picture 79 and the train of picture 72 lengthened to five cars, on a track that crosses the whole screen.
- **Over everything:** it covers the tabs, the tab bar and any guide. The welcome note raised at launch waits underneath and is there when it goes. Under it nothing is visible to VoiceOver or a UI test.

## The screen, top to bottom

| Part | What it is | Numbers |
|---|---|---|
| Name | `AppInfo.name`, bold, 59.5 points (a large title's 34, 75% larger), one line (shrinks to 60% before it would wrap) | Its top at a fifth of the screen's whole height, and never less than 24 points under the status bar (`LoadingLayout.titleTop`); 16 from each side at the least |
| Space | Flexible, at least 24 points | Equal to the space under the words, so the words sit halfway between the name and the tabs |
| Headline | "Waiting to hear from PATH.", bold, 29.75 points (a headline's 17, 75% larger), one line only (shrinks to 60% rather than wrap: on a 402-point phone it shrinks to about 27 to fit) | |
| Detail | "Independent app, not affiliated with PATH or the Port Authority of NY & NJ.", 26.25 points (a subheadline's 15, 75% larger) at 88% strength, as many lines as it needs, centred | 24 points from each side; 4 between headline and detail |
| Space | Flexible, at least 24 points | |
| Tabs | Trains, Issues, Widget: the tab bar's own symbols (38.5 points in a 49-point frame) and names (21 points, semibold), all 75% larger than the tab bar's, at 90% strength, at a fixed text size | 32 points apart; 16 above the track |
| Track and train | A 2-point line across the whole width at 28% strength; the drawn part behind the train's nose at 90%; the five-car train in the words' colour (`TrainLoader`) | 24 points high; 16 above the credit |
| Credit | "Developed by" (21 points, a caption's 12 made 75% larger, at 75% strength) over "Samuel Folledo" (26.25 points semibold, a subheadline's 15 made larger), centred, one line each (`FirstLoad.credit`, the name from `AppInfo.developer`) | 8 points above the bottom safe area |

## The train

- **One trip, never repeated** (the owner, 2026-12-08: "go from left all the way to the right of the screen instead of just disappearing"). The trip runs from the train wholly off the left edge (0) to wholly off the right edge (1). Two points on it (`TrainRun.Stops`): `bend`, where its nose meets the right edge, and `hold`, where only its last car (and the gap behind it, 22 of the figure's 112 units) is left on screen. The track fills in behind the nose. `TrainRun`:
	- **While loading goes on** it runs at cruise speed, a whole trip in **2.4 seconds**, until its nose meets the right edge, and keeps going off the edge, slowing smoothly from there (its speed carries on without a jolt and decays exponentially) towards `hold` without reaching it. So it never stops with the whole train on screen: only a load that goes on past about 2 seconds keeps its last car waiting at the edge (the owner, 2026-12-09: "keep going to the right until it cant be seen anymore, and not stop on the right side unless theres a lot more things to fetch and load"; d-20261209-01).
	- **When the wait ends** it speeds up evenly from its speed at that moment and leaves the screen at an average of **twice cruise speed**, never in less than 0.3 seconds. **Loading is over when the last car is gone**: then the screen fades (`TrainRun.endTime`). A load that ends at 0.3 seconds is a trip of about 1.4 seconds; one that ends after 10 seconds runs its last car off in 0.3.
- The train is `TrainFigure`: four coaches 20 units long with gaps of 2, and a lead car with a rounded nose and a windscreen; three windows and two wheels a car; 112 by 10 units in all. On screen it is 96/176 of the track's width long, at those proportions (`LoadingLayout.trainSize`): 219 by 19.6 points on a 402-point phone.
- **Reduce Motion:** the train stands still about a third of the way across (`TrainRun.still`), and the screen goes the moment the wait ends.

## Accessibility

- The screen is one element: VoiceOver reads the name, the headline and the detail, and marks it as changing. The tabs and the train are hidden from it.
- Identifier `loadingScreen`.
- `-showLoadingScreen YES` on the command line shows it and keeps it, for screenshots and tests; `-showLoadingScreen 3` shows it and ends its wait after 3 seconds, to see the train leave. Either way neither a schedule on the phone nor the 8-second limit ends it.

## iOS's launch screen

iOS's own launch screen, what shows while the app starts and before it draws, is the loading screen without its moving train: the accent colour, the name, the two lines, the tabs and the empty track, in the same places (`PathGlance/App/LaunchScreen.storyboard`, named by `UILaunchStoryboardName` in `Config/PathGlance-Info.plist`). When the loading screen takes over, only the train appears; when it does not, the launch screen gives way to the app. The owner, 2026-12-08: first the accent colour in place of the generated white (over keeping it white or making it black), then "put everything in the loading screen except for the moving train" after a long start showed nothing but blue.

- **On every launch**, not only the first: iOS shows it while the app starts, so every start shows "Waiting to hear from PATH." for a moment, however good the schedule on the phone is.
- **Laid out by hand to match `LoadingScreen`**, in its numbers: the name's top at a fifth of the height and at least 24 under the status bar; the words 24 in from each side, halfway between the name and the tabs (a hidden spacer view); the tabs 16 above the train's 24-point frame; the 2-point track at 28% along that frame's bottom, 16 above the credit, which sits 8 above the bottom safe area. Every size is the same fixed number on both sides (`LoadingLayout`'s), so the lines are as far apart in UIKit as in SwiftUI, and the headline shrinks to the same width in both. Measured on an iPhone 17 Pro simulator: every line of text within a point of where the loading screen draws it. A change to one is a change to the other.
- **Fixed sizes**: the launch screen's words do not follow the phone's text size, as `LoadingScreen`'s do; at a text size other than the default they move when the app takes over.
- iOS keeps a copy of the launch screen: after changing it, delete the app to see the new one.
- **Why a start can be long**: measured on the simulator with a debug build, about 1.8 seconds go to iOS loading the app's libraries before any of its code runs, and about 0.6 to the app's own start (of which about 0.1 is the widget preview's first board). A start after a long time, or with Xcode attached, is slower still. The launch screen covers all of it.

## Not done

- No least time beyond the trip: a quick first download is a quick trip (about 1.4 seconds at the shortest).
