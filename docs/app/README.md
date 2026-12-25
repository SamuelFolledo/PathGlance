# The app

> **Code:** `ContentView` (`PathGlance/App/ContentView.swift`), `AppModel`, `MyApp`

## Summary

- Three tabs: **Trains**, **Issues**, **Widget**. Settings is a sheet opened from the Widget tab's gear button, not a tab. (decided 2026-11-23)
- The tab bar is the app's own, not the system's, for two things the system's cannot do: a station button beside it, and sheets that run on underneath it while it stays in view. (decided 2026-11-23)
- The station button sits at the left of the tab bar and opens the station list (`StationMenu`). Tapping the tab already showing resets it. (decided 2026-11-23)
- Tapped from the Issues or Widget tab, the station button first brings the Trains tab forward, then opens the list over it: choosing a station is about the trains. (decided 2026-11-25)
- Issues and Widget have a small centered title pinned over the content with no background, so the list shows through above it (`glassHeader`, `TabTitle`; see [Glass headers](../shared/ui.md#glass-headers)). (decided 2026-11-23)
- The first thing a new user sees is the welcome note. See [Welcome note and guides](welcome-and-guides.md). (decided 2026-11-23)
- On a fresh install, a blue loading screen covers the app until the first schedule download ends. See [Loading screen](loading.md). (decided 2026-12-08)
- All three tabs stay alive, one showing (`ContentView.page`). Each page is an accessibility container of its own, and the one showing is on top, so a touch (VoiceOver's, or XCTest's hit test) reaches what is drawn there first and not a hidden tab's header lying at the same place. The hidden tabs' contents are still in the accessibility tree: `accessibilityHidden` on the page (asked since 2026-12-04) and folding the page into one element (`children: .ignore`, asked since 2026-12-24) did not take them out in the iOS 27 simulator, as with "Now" behind the tab bar before it was taken out of the hierarchy. (decided 2026-12-24)

## Pages

| Doc | Screen | Code |
|---|---|---|
| [Trains](trains.md) | The home tab: trains from your station, per destination | `TrainsView`, `TrainListPage` |
| [Issues](issues.md) | PATH's open and ended issues | `IssueViews.swift`, `IssueWords.swift` |
| [Widget and Settings](widget.md) | The lock screen widget's look, presets, and the Settings sheet | `WidgetView`, `OptionViews.swift` |
| [Settings](settings.md) | The Settings sheet row by row: labels, values, what each stores | `SettingsSheet`, `SettingsText` |
| [Welcome note and guides](welcome-and-guides.md) | Every popup that explains before acting | `Guide`, `GuideView` |
| [Loading screen](loading.md) | The blue screen while a fresh install waits for its first schedule | `FirstLoad`, `FirstLoadScreen`, `LoadingScreen` |

## Name

The app's name is **PathGlance** everywhere: display name, Xcode project, targets, folders, bundle IDs (`com.samuelfolledo.PathGlance`, `.Widget`), App Group (`group.com.samuelfolledo.PathGlance`), site and GitHub repo. (decided 2026-11-23; project and IDs renamed 2026-11-26)

## Open questions

- The app icon: candidates are on the design page ([visuals](../visuals/README.md)).
