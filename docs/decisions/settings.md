# Decisions: Settings

Decisions about the Settings sheet: Preferences, Lines preferred, Text size, Schedule, Learned day types, Muted issues, Restore defaults and Support the app.

Newest first, one bullet per decision, worded as it was written on the day. A bullet marked **Replaced** links to the decision that took its place. The index of every decision is [`README.md`](README.md); the owning doc under [`app/`](../app/README.md) or [`shared/`](../shared/README.md) says how it works now and wins when the two disagree.

## 2026-12-15

- <a id="d-20261215-02"></a>**The Header blur slider sets Custom as a share of Apple's soft edge: 50% to 150% in steps of 5% (twenty-one stops), Apple's look (100%) the marked middle stop, 75% the default and its Reset; the card reads "75% of Apple's"; stored under `headerShareOfApple`, the earlier `headerSoftness` forgotten.** The owner (see [Shared](shared.md#d-20261215-04)): "The slider sets the factor, relative to Apple's: Apple's = 100% at the middle stop; default = 75%; e.g. 50%–150% in 5% steps … where 75%, 90%, 100% and 110% are stops … The card shows the value relative to Apple's … Migrate stored values cleanly (new key is fine)." Also found the same day: the owner did not see the slider because the phone had a build from a working copy two commits behind, made before the slider came back; the card is open by default and the phone's preferences showed it open with Custom chosen. Unit-tested (`SliderStepsTests.theHeaderBlurHasTwentyOneStopsWithApplesLookInTheMiddle`, `AppModelTests.theHeaderShareOfApplesIsStoredBroughtOntoAStopAndRestored`, `aSoftnessKeptByAnEarlierSliderIsForgottenAtLaunch`); the card seen in a simulator picture; installed on the owner's phone, not yet seen there. Replaces the scale of [the slider back](#d-20261215-01). → [Settings](../app/settings.md#header)
- <a id="d-20261215-01"></a>Its scale is **replaced** by [a share of Apple's, 50% to 150%](#d-20261215-02) (2026-12-15, later the same day); the slider being back stands. **The Header blur slider is back in Settings › Header, under Apple's / Custom: the same stepped control as before, 0.05 to 0.35 in steps of 0.025 (thirteen stops), Apple's look (0.20) the middle stop and marked under the track ("Middle stop: Apple's look"), the default 0.15 a stop of its own, "Reset to default" under it, dimmed under Apple's, applied when the finger lifts; stored under `headerSoftness`.** The owner (C3): "Bring the softness slider back … active for Custom (dimmed under Apple's), with a mark/label at Apple's look and a Reset to default (0.15) … Migrate cleanly"; then: "bring back the STEP slider we used to have … discrete steps with tick marks, Apple's look at the middle stop, Reset to default … 0.05–0.35 in steps of 0.025 gives 13 stops with 0.20 in the middle and 0.15 on a stop." Migration: what the slider kept until 2026-12-14 (`headerBlurOnAppleScale`, `headerBlur`) is still removed at launch and never read; the new key starts empty, so every rider starts at 0.15. Seen in simulator pictures of the card (a temporary build that opened Settings expanded, never committed). → [Settings › Header](../app/settings.md#header)

## 2026-12-14

- <a id="d-20261214-02"></a>The slider's removal is **replaced** by [the slider back](#d-20261215-01) (2026-12-15); the choice for everyone and Custom by default stand. **The Header blur slider and its Reset leave Settings; the Header card keeps Apple's / Custom for everyone, Custom by default.** The owner's answer Q6c: remove the slider and Reset, keep the choice, and make Custom's softness a theme value of 20%. A softness the slider kept (`headerBlurOnAppleScale`, or the older `headerBlur`) is removed at the next launch and by Restore defaults (`AppModel.forgetHeaderBlur`), since no control is left to change it back. The card's value beside its title is now the effect's name. Replaces the slider of ["Header blur", both ends of its slider, and a reset under it](#d-20261212-42) and [it applies when it lifts](#d-20261212-11). → [Settings](../app/settings.md#header)
- <a id="d-20261214-01"></a>**Settings › Header (Apple's or Custom) stays visible to everyone, and PathGlance's default stays Custom.** The owner: "Settings → Header switch (Apple's / Custom): it stays visible to everyone (decided). PathGlance's default stays Custom (the owner now prefers our HeaderView/HeaderFade over Apple's built-in for PathGlance)." Nothing in the code changed for it (`Theme.Header.effect` was already `.custom`); the doc comments of `HeaderEffect`, `HeaderFade`, `BlurView`, `HeaderContainerView`, `FooterContainerView` and the card say so, and [UI](../shared/ui.md#apples-and-custom-side-by-side) shows both side by side, light and dark. Ends the wait "until the owner has tried both on the phone". → [Settings](../app/settings.md#header), [UI](../shared/ui.md#glass-headers)

## 2026-12-13

- <a id="d-20261213-03"></a>**The Settings card "Header blur" is named "Header".** The owner: "1h 2": the card holds the effect (Apple's or Custom) and the blur, so it is named for the header; the slider inside keeps the name "Header blur" and its identifiers (`settings-header-blur`, `headerBlurSlider`) are unchanged. Replaces the card's name in [2026-12-12](settings.md#d-20261212-42). → [Settings](../app/settings.md#header)

- <a id="d-20261213-02"></a>**Replaced** by [the owner's pick, Equal on screen](shared.md#d-20261213-09) (2026-12-13); the card is removed. **A debug-only Settings card compares three ways to show a preset strip's peeks.** The owner: "I want to know how symmetric would look like. Can you add a settings item for me to see the other options?" "Preset strip peek (debug)": As built, Fade at the island, Equal on screen, applied at once and never stored (`StripPeek`, `StripRest.hidden`, `StripRest.shift`). → [Settings](../app/settings.md#preset-strip-peek-debug-builds-only)

- <a id="d-20261213-01"></a>**Text size changes as the knob moves; a slider applies as it moves by default.** The owner: "font changes was not causing any UI issues or lag, so leave it as is (and since this is Apple's default behavior, we'll also make it FolledoUI's default behavior with a param that applies it at the end)". `SliderRow` writes at every stop by default (`SliderApply.whileDragging`); Header blur asks for `.onRelease`. Replaces [Text size changing on release](settings.md#d-20261212-43) (2026-12-12), in that part. → [Settings](../app/settings.md#text-size)

## 2026-12-12

- <a id="d-20261212-42"></a>**Replaced** in its name by ["Header", 2026-12-13](settings.md#d-20261213-03), and its slider and reset by [their removal, 2026-12-14](#d-20261214-02). **"Header blur", both ends of its slider, and a reset under it.** The owner, 2026-12-12: rename the card "Adjust header blur" to "Header blur" (a deliberate exception to [labels that start with a verb](widget.md#d-20261129-07)); "I cant put it all the way to the right, theres a small gap"; and a "Reset to default" under the slider like Text size's. The gap: the slider ran on decimal values that do not divide into whole steps, and stopped at 65%; it now runs on its twelve stops (`SliderSteps`), 15% to 70%. The reset sets 35% and is disabled there (`SliderReset`). → [Settings](../app/settings.md#header)

- <a id="d-20261212-43"></a>**Text size has the same stepped slider, and its text changes when the finger lifts.** The owner, 2026-12-12: "Back to phone size" becomes "Reset to phone's text size" with no second line, and the slider looks and behaves like Header blur's. The size's name stands beside the card's title and follows the knob; the app redraws on release, a tap on the track or a VoiceOver step. Chosen by the builder over changing live (the owner left it open): redrawing the whole app at every stop lays the sheet out again under the finger. `AppModel.textSizeDetail` is gone. → [Settings](../app/settings.md#text-size) **Replaced** in part (the text changes as the knob moves) by [2026-12-13](settings.md#d-20261213-01).

- <a id="d-20261212-11"></a>**Replaced** by [the slider leaving Settings](#d-20261214-02) (2026-12-14). **The header blur slider follows the finger and applies when it lifts.** The owner, 2026-12-12: "theres a delay when dragging the slider's value, can we make this more responsive and have the update wait until the slider has been set before making any changes". The knob and the percentage beside the title move with the finger; the stored value and the headers change when the drag ends, and at once for a tap on the track or a VoiceOver step (`SliderRow`, `SliderDraft`). The lag was every stop redrawing all three tabs and the sheet, writing the preference and setting up every header's blur layers again. A candidate default for FolledoUI's slider. → [Settings](../app/settings.md#header)
## 2026-12-03

*Fifth round, after the owner saw the fourth on their phone. Built and seen in the simulator, dark and light.*

- <a id="d-20261203-05"></a>**Where a copy came from is asked of StoreKit** (`AppTransaction`: sandbox is TestFlight, production the App Store, xcode development), once at launch, in place of the receipt's file name, which iOS 18 deprecated. Until StoreKit answers, a release copy behaves as the App Store's: tip links hidden. → [Widget and Settings](../app/widget.md)

## 2026-11-30

*Second round of feedback on TestFlight build 2, after the owner saw the three widgets on a real lock screen. All built; none of it seen on a lock screen yet.*

- <a id="d-20261130-11"></a>"Support the app" (the tip links) shows in debug and TestFlight copies and is hidden in the App Store copy; the website keeps the links. A TestFlight copy is told by its receipt's name. → [Widget](../app/widget.md#settings-sheet) **Replaced** in part by [Where a copy came from is asked of StoreKit, not the receipt's name](settings.md#d-20261203-05) (2026-12-03).

### Proposed, awaiting the owner's confirmation

- <a id="d-20261130-18"></a>"Support the app" only outside the App Store copy is **confirmed** by the owner (2026-12-02).

## 2026-11-29 (evening)

### Settings, schedules and wording (same feedback, second pass)

- <a id="d-20261129-36"></a>A schedule is listed once in Settings. PATH's page was read in no fixed order, so the same schedule was filed again at every download; trains are now put in one order first, and the duplicates already on a phone are folded together. The list is headed "Earlier schedules". → [Widget](../app/widget.md#settings-sheet)
- <a id="d-20261129-37"></a>Debug builds only: a stored schedule opens to show what it holds, line by line. → [Widget](../app/widget.md#settings-sheet)
- <a id="d-20261129-38"></a>A learned day opens to show how the schedule it ran differs from its usual one. → [Widget](../app/widget.md#settings-sheet)
- <a id="d-20261129-42"></a>Muting a kind from Settings asks first, with the same guide as an issue's sheet. → [Guides](../app/welcome-and-guides.md)
- <a id="d-20261129-45"></a>Restore defaults: the first box reads "Keep favorite stops, line order and hidden lines", which is what it always kept. → [Guides](../app/welcome-and-guides.md)

## 2026-11-29

- <a id="d-20261129-75"></a>Text size zero is exactly the phone's text size; the one-step boost is gone and zero reads "Phone size". Built. → [Widget](../app/widget.md#settings-sheet)
- <a id="d-20261129-76"></a>Restore defaults: the favorite stops box also keeps the lines preferred, their order and which are hidden. Still three boxes; it reads "Keep favorite stops and line order". Built. → [Welcome note and guides](../app/welcome-and-guides.md)

## 2026-11-27

- <a id="d-20261127-05"></a>Settings sheet reworked: no subtitle under its title; "Station" is "Preferences" and holds From, Location access and Muted issues; a new "Lines preferred" group follows it; no row is only text. Built. → [Widget](../app/widget.md#settings-sheet)
- <a id="d-20261127-06"></a>"Lines shown" is "Lines preferred": it moved from the Widget tab to Settings, starts folded, and its rows can be dragged into the order you want. The order leads the Trains tabs, the rectangle widget's rows and the round widget's first line. Built. → [Widget](../app/widget.md#settings-sheet)
- <a id="d-20261127-08"></a>Text size follows the phone: the slider adds steps to, or takes them from, the phone's own text size. Built. → [Widget](../app/widget.md#settings-sheet)
- <a id="d-20261127-09"></a>Restore defaults asks what to keep: favorite stops, muted issues, lock screen presets. All three boxes start unticked every time. Built. → [Welcome note and guides](../app/welcome-and-guides.md)
- <a id="d-20261127-10"></a>"Learned day types" is hidden until there is something in it. "Timetables" is folded into Schedule and only listed when there is more than one. Schedule's rows are "Last updated" and "Schedule". Built. → [Widget](../app/widget.md#settings-sheet)
- <a id="d-20261127-17"></a>**The owner has not seen this one yet:** the app still draws one step above the phone's text size at "Standard", because that is the size every screen was designed and approved at. → [Widget](../app/widget.md#open-questions) **Replaced** by [Text size zero is exactly the phone's text size](settings.md#d-20261129-75) (2026-11-29).
