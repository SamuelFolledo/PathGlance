# Welcome note and guides

> **Code:** `Guide` (`PathGlance/DesignSystem/UI/Alert/Guide.swift`: the type, the welcome note, the location step) · `GuideView`, `WideButton` (`GuideView.swift`) · raised with `AppModel.ask(_:)`, `showWelcome()`, `offerLocation()` · shown in an `appSheet` popup from `ContentView` · the other guides are built where they are raised: `StationChoice.guide`, `SettingsText.hideLineGuide` and `restoreGuide`, `AppModel.clearFavorites`, `IssueKind.muteStep`, `WidgetWords.hideHeaderGuide`

## Summary

- A **guide** is a short explanation shown before an action that matters: a title, one point per line, then the buttons. How it is drawn and how its buttons behave is in [Components](../shared/components.md#guides).
- Most can be ticked **"Don't show this again"**; the tick is a square check box ([UI rules](../shared/ui.md#check-marks)). A silenced guide's action just runs. A destructive, irreversible one always asks.
- Buttons fill the popup's width: one spans it, two split it evenly (`WideButton`). (decided 2026-11-23)
- Silenced guides are a list of ids kept under `silencedGuides` in the app's own settings ([Storage](../shared/storage.md)); **Restore defaults** clears it, so they all show again.
- The **welcome note** is a guide with one button, shown when the app opens until it is silenced. A **location step** follows it once, on a phone that has never been asked.
- There are nine guides. Every word of each is below, as in code.

## Welcome note (`welcome`)

- **Raised:** when the app opens (`AppModel` init, `Guide.showsWelcomeAtLaunch`), every launch until silenced; and from Settings > About > Welcome note at any time, silenced or not. The `-skipWelcome YES` launch argument suppresses the launch showing, for UI tests and screenshots.
- **Title:** "Welcome to PathGlance" (the app's display name, `AppInfo.name`).
- **Points:**
  1. "This is an independent app. It is not made, endorsed or supported by PATH or the Port Authority."
  2. "The next train or two on each line are live from PATH's own feed. They have a green dot, or a yellow one when running late."
  3. "Every other time is PATH's published schedule. PATH can change it, and trains can run early or late."
  4. "Your location is only used to pick the nearest station, and it stays on your phone."
  5. "Add a lock screen widget from the Widget tab, and press and hold almost anything for more."
- **Numbered:** the points are drawn as a numbered list, 1 to 5 (`Guide.isNumbered`), and read with their numbers by the screen reader; other guides stay plain paragraphs. (decided 2026-11-25)
- **Buttons:** "Got it" (one, full width); there is no cancel button. **Can be silenced:** yes, with "Don't show this again".
- **After "Got it":** the location step below, if it applies. Closing the note with the X or a tap outside does not lead to it.
- **Stored:** only the silencing, as `welcome` in `silencedGuides`.

(decided 2026-11-23; "(yet)" left the first point on 2026-11-29)

A fuller onboarding (a swipeable carousel, one page per point, each with a picture) is planned for after the look is final; see [`todos.md`](../todos.md).

**Tested:** `GuideTests.swift`: `welcomeShowsAtLaunchUntilSilenced`, `welcomeOnlyInformsAndCanBeSilenced`, `onlyTheWelcomeNoteIsNumbered`. `AppModelTests.swift`: `theWelcomeNoteOpensWithTheAppUntilSilencedAndOnRequest`.

### The location step (`welcome-location`)

- **Raised:** 0.4 seconds after the welcome note's "Got it" (so the note has left the screen), only on a phone where iOS has never been asked about location and the user has not already said "Not now" (`Guide.offersLocation`, `AppModel.offerLocation`). Re-opening the welcome note from About follows the same rule, so it does not ask again once the question is settled.
- **Title:** "Start from your nearest station?"
- **Points:**
  - "Allow location and PathGlance starts from the PATH station nearest you."
  - "The lock screen widgets can then follow you from station to station."
  - "Your location is only used to pick the station, and it stays on your phone."
  - "Without it the app starts from Journal Square. You can pick any station yourself, and allow location later in Settings."
- **Buttons:** "Not now" and "Allow location".
  - "Allow location" raises the system's own question for access while using the app, with the sentence "PathGlance uses your location to show trains from the nearest PATH station."
  - "Not now" is remembered (`locationOfferDeclined`, true), and the app never asks by itself again; Settings > Preferences > [Location access](settings.md#location-access) and "Use my location" in the station list still can. Restore defaults forgets the answer.
  - The X or a tap outside closes it without remembering anything, so it is offered again after the next welcome note.
- **After:** allowed, the From station becomes the nearest one; declined either way, it stays Journal Square.
- **Can be silenced:** no. It has no "Don't show this again": it only ever shows until it is answered.

**Tested:** `AppModelTests.swift`, `afterTheWelcomeNoteTheLocationQuestionFollowsWhileIosHasNeverBeenAsked`.

## Guides before an action

| `id` | Raised from | Title | Buttons | Can be silenced |
|---|---|---|---|---|
| `change-station` | Choosing a station, or the nearest, in the [station menu](../shared/components.md#station-menu) (Trains title, station button, Settings > From), **without location access only**: with it a pick is not asked about, it waits for Save on the Trains tab ([Trains](trains.md#title-from-journal-square), 2026-12-11) | "Start from \<station\>?", or "Start from the nearest station?" | Cancel · Change | yes |
| `hide-line` | Unticking a line under Settings > [Lines preferred](settings.md#lines-preferred) | "Hide trains to \<station\>?" | Cancel · Hide | yes |
| `clear-favorites` | Station menu > Clear favorite stops (`AppModel.clearFavorites`) | "Clear all favorite stops?" | Cancel · Clear (destructive) | yes |
| `mute-issues` | "Mute issues like this" in an issue's sheet, or ticking a kind under Settings > [Muted issues](settings.md#muted-issues) | "Mute \<kind, plural, lower case\>?" ("Mute delays?") | Cancel · Mute | yes |
| `unmute-elevator` | The same two places, unmuting elevator notices | "Unmute elevator and escalator notices?" | Cancel · Unmute | yes |
| `restore-defaults` | Settings > [Restore defaults](settings.md#restore-defaults) | "Restore defaults?" | Cancel · Restore (destructive) | no |
| `hide-widget-header` | Widget tab > unticking "Show the station from" (`WidgetWords.hideHeaderGuide`) | "Hide the station row?" | Cancel · Hide | yes |

- A destructive confirming button is red instead of the brand colour.
- A guide that has been silenced does not show: its action runs at once, as if confirmed.
- Unmuting any kind but elevator notices asks nothing: it just happens (`IssueKind.muteStep`).
- One "Don't show this again" covers every use of that id: silencing `mute-issues` for delays silences it for every kind, and `change-station` for every station.

### Points, as in code

**`change-station`** (`StationChoice.guide`)
- "The Trains tab and the lock screen widgets will show trains from \<station\>." For the nearest: "…from the nearest station."
- One of:
  - the nearest was chosen: "The station follows your location from now on."
  - a station, with location allowed: "It stays on this station until you choose another, or pick the one under "Nearest to you"." (still in `StationChoice.guide`, but not raised since 2026-12-11: `StationMenu` asks only without location)
  - a station, without location: "It stays on this station until you choose another."
- On Change: the station is remembered as the one to start from (none, for the nearest).

**`hide-line`** (`SettingsText.hideLineGuide`)
- "They leave the lock screen widgets and the tabs on Trains."
- "A station left with one line gives it the whole rectangle widget, with more times."
- "A station whose only line this is still shows it."
- On Hide: the line is added to the hidden ones.

**`clear-favorites`**
- "The train list goes back to two columns: your station and the destination."
- "You can pick favorites again at any time, with the star beside a station."
- On Clear: every favorite stop is dropped, and so is the list of hidden columns.

**`mute-issues`** (`IssueKind.muteStep`)
- "Issues of this kind will still be listed in the Issues tab."
- "They will no longer count on the Issues badge or show as banners on Trains."
- "They will no longer show on the lock screen widgets." For delays the same point goes on: " That includes the warning signs for late trains." ("the ? and ! delay marks" until 2026-12-02)
- For Notices only, before the last point (`IssueKind.muteLimit`, 2026-12-11): "Notices are everything PATH posts that is not a delay, a suspension, planned work or an elevator. A big one, such as a station closed or trains bypassing a stop, is never muted."
- "Unmute here or in Settings, under Muted issues."
- On Mute: the kind is added to the muted ones.

**`unmute-elevator`**
- "PATH posts these often, and several are usually open at once."
- "Each will count on the Issues badge, show as a banner on Trains and put a warning sign on the lock screen widgets."
- On Unmute: elevator notices are no longer muted.

**`restore-defaults`** (`SettingsText.restoreGuide`)
- "Every setting goes back to how a fresh install has it: station, all three widgets' looks, favorite stops, the lines you prefer and their order, muted issues and text size."
- "Tick a box to keep that part as it is now."
- "Explanations you ticked "Don't show this again" on will show again."
- "The schedule, the issue history and what the app has learned about holidays are always kept."
- Then its three boxes: see [below](#boxes-to-tick-before-confirming).

**`hide-widget-header`** (2026-11-27)
- "The widget will show only its train lines, with nothing above them."
- "This suits you if you always ride from the same station, or only care about certain lines."
- "The time it last updated and the refresh tap are on that row, so they go too. A warning sign about your station moves to the first line." (2026-12-02; the sign used to go with the row)
- "Tick Show the station from again to bring the row back."
- On Hide: the Rectangle's top row is switched off in the look being edited.

**Tested:** `PreviewAndMenuTests.swift`, `changingTheStationSaysHowLongItStays`. `WidgetAndSettingsWordsTests.swift`, `hidingALineIsExplainedAndHidesOnConfirm`, `hidingTheStationRowIsExplainedFirst`. `AppModelTests.swift`, `clearingFavoritesAsksFirst`, `aSilencedGuideJustRunsAndOneThatCannotBeSilencedAlwaysAsks`. `GuideTests.swift`, `otherGuidesKeepTheirCancelButton`, `silencingOneGuideLeavesTheOthers`. The muting guides: `IssueWordsTests.swift`.

## Boxes to tick before confirming

A guide can carry `options`: square check boxes above "Don't show this again" and its buttons, all unticked each time it opens, handed to the guide when the confirming button is tapped. Restore defaults is the one that has them: "Keep favorite stops, line order and hidden lines", "Keep muted issues", "Keep lock screen presets". (2026-11-27, 2026-11-29)

What each box keeps, what Restore defaults always resets whatever is ticked, and what it never touches are listed line by line in [Settings](settings.md#restore-defaults).

## What is stored

| Key (the app's own settings) | Holds | Written when | Cleared by |
|---|---|---|---|
| `silencedGuides` | A list of guide ids | A guide is confirmed with "Don't show this again" ticked | Restore defaults |
| `locationOfferDeclined` | True | "Not now" on the location step | Restore defaults |
| `skipWelcome` | A launch argument, not a setting | `-skipWelcome YES` | |

The rest is in [Storage](../shared/storage.md).

## Open questions

- **Welcome note redesign**, once the app's look is final: scrollable, several pages, an image or screenshot separating each point, a bigger title. Recorded in [todos](../todos.md); not built.
