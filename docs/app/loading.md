# Loading screen

> **Code:** `FirstLoad` (`PathGlance/App/FirstLoad.swift`: when it shows, its words, the launch argument) · `FirstLoadScreen` (`FirstLoadScreen.swift`: the app's name, words, colour and tabs) · `LoadingScreen`, `LoadingTab`, `LoadingLayout`, `TrainLoader`, `TrainShape`, `TrainRun`, `TrainFigure` (`PathGlance/DesignSystem/UI/Loading/`) · shown from `ContentView` · state: `AppModel.startsWithLoadingScreen`, `firstLoadEndedAt` · tested: `LoadingScreenTests.swift`

## Summary

- **When:** only when the app opens with no schedule at all on the phone: a fresh install, or a lost schedule file. Its wait ends when a schedule arrives or the first download from PATH ends without one; then its train leaves the screen and the screen fades away. After a failure the Trains tab shows what it shows without a schedule. A phone with a schedule never sees it, however old the schedule is. (decided 2026-12-08)
- **Look:** the owner's pick **E** from the design page (2026-12-08): picture 83's blue screen, in the app's accent colour (`Theme.Colors.brand`: `#0080B8` light, `#0095D3` dark; the owner, 2026-12-08, in place of 83's `#0082C6`) with white words; the app's name about a fifth of the way down; "Waiting to hear from PATH." on one bold line with the independence line under it, halfway between the name and the bottom; at the bottom the three tabs as in picture 79 and the train of picture 72 lengthened to five cars, on a track that crosses the whole screen.
- **Over everything:** it covers the tabs, the tab bar and any guide. The welcome note raised at launch waits underneath and is there when it goes. Under it nothing is visible to VoiceOver or a UI test.

## The screen, top to bottom

| Part | What it is | Numbers |
|---|---|---|
| Name | `AppInfo.name`, large title, bold, one line (shrinks to 60% before it would wrap) | Its top at a fifth of the screen's whole height, and never less than 24 points under the status bar (`LoadingLayout.titleTop`) |
| Space | Flexible, at least 24 points | Equal to the space under the words, so the words sit halfway |
| Headline | "Waiting to hear from PATH.", headline, bold, one line only (shrinks to 60% rather than wrap) | |
| Detail | "Independent app, not affiliated with PATH or the Port Authority of NY & NJ.", subheadline at 88% strength, as many lines as it needs, centred | 24 points from each side; 4 between headline and detail |
| Space | Flexible, at least 24 points | |
| Tabs | Trains, Issues, Widget: the tab bar's own symbols (22 points) and names (caption, semibold), at 90% strength, at a fixed text size | 32 points apart; 16 above the track |
| Track and train | A 2-point line across the whole width at 28% strength; the drawn part behind the train's nose at 90%; the five-car train in the words' colour (`TrainLoader`) | 24 points high; 16 from the bottom safe area |

## The train

- **One trip, never repeated** (the owner, 2026-12-08: "go from left all the way to the right of the screen instead of just disappearing"). The trip runs from the train wholly off the left edge (0) to wholly off the right edge (1); `hold` is the point where its nose meets the right edge. The track fills in behind the nose. `TrainRun`:
	- **While loading goes on** it runs at cruise speed, a whole trip in **2.4 seconds**, until 80% of the way to `hold`; then it slows smoothly (its speed carries on without a jolt and decays exponentially), creeping towards `hold` without reaching it. However long loading takes, it waits with its nose at the right edge.
	- **When the wait ends** it speeds up evenly from its speed at that moment and leaves the screen at an average of **twice cruise speed**, never in less than 0.3 seconds; the screen fades when it is gone (`TrainRun.endTime`). A load that ends at 0.3 seconds is a trip of about 1.4 seconds; one that ends after 10 seconds runs off in about 0.4.
- The train is `TrainFigure`: four coaches 20 units long with gaps of 2, and a lead car with a rounded nose and a windscreen; three windows and two wheels a car; 112 by 10 units in all. On screen it is 96/176 of the track's width long, at those proportions (`LoadingLayout.trainSize`): 219 by 19.6 points on a 402-point phone.
- **Reduce Motion:** the train stands still about a third of the way across (`TrainRun.still`), and the screen goes the moment the wait ends.

## Accessibility

- The screen is one element: VoiceOver reads the name, the headline and the detail, and marks it as changing. The tabs and the train are hidden from it.
- Identifier `loadingScreen`.
- `-showLoadingScreen YES` on the command line shows it and keeps it, for screenshots and tests; `-showLoadingScreen 3` shows it and ends its wait after 3 seconds, to see the train leave. Either way a schedule on the phone does not end it.

## iOS's launch screen

iOS's own launch screen (what shows before the app draws) is the accent colour too (`UILaunchScreen` → `UIColorName` = `AccentColor` in `Config/PathGlance-Info.plist`, in place of the generated white one), so a fresh install goes from blue to the same blue with no white flash. Every other launch shows the blue for a moment before the app. Decided 2026-12-08 by the owner, over keeping it white or making it black.

## Not done

- No least time beyond the trip: a quick first download is a quick trip (about 1.4 seconds at the shortest).
