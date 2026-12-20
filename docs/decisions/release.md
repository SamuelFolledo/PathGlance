# Decisions: Release

Decisions about getting the app out: releases, TestFlight, the site and landing page, the App Store listing, and how the tests are run.

Newest first, one bullet per decision, worded as it was written on the day. A bullet marked **Replaced** links to the decision that took its place. The index of every decision is [`README.md`](README.md); the owning doc under [`app/`](../app/README.md) or [`shared/`](../shared/README.md) says how it works now and wins when the two disagree.

## 2026-12-20

- <a id="d-20261220-01"></a>**Demo mode's "Go to date" scene stands at today, at the demo's 8:14 AM in New York, so the date picker's selected day and its ringed today are the same day.** The system's date picker always rings the real today; with the demo's Wednesday (Dec 16) selected, the picture showed two marked days. The owner, 2026-12-20, D9, option 1: for that one scene the demo's moment becomes the real today at 8:14 AM. `-demoOpen date` makes `DemoMode` use today's date at the demo's time unless `-fixedNow` names a moment (`DemoMode.moment(opening:real:)`); every other scene keeps Dec 16. The scene's picture now changes each day, so it is left out of the FolledoUI before-and-after comparison; "What never to show" no longer needs the calendar line. Unit-tested; seen in a `scripts/shots.sh` picture. → [Demo](../process/demo.md#go-to-date-stands-at-today), [FolledoUI move](../process/folledoui-migration.md#proving-it-looks-the-same)

## 2026-12-18

- <a id="d-20261218-01"></a>**A Debug build has a demo mode, from launch arguments: a fixed clock (`-fixedNow`, `-demo YES` at Wednesday, December 16, 2026, 8:14 AM), an offline sample feed (`-offlineFeed`: a schedule, live trains and five issues made up on PATH's lines, nothing fetched, nothing stored), and arguments that open each screen worth showing; `scripts/shots.sh` pictures every one of them, light and dark, upright and on its side.** The owner: "build a demo mode now, so another Claude session can record the demo videos and pictures before the app moves onto FolledoUI." It is also step P0 of the [FolledoUI move](../process/folledoui-migration.md) (the frozen clock, the offline feed, `-forceLandscape`, the picture script). Only Debug builds read the arguments (`#if DEBUG`); the sample data is not in a release build. **My choices:** one sample that shows every state at once (a delay on NWK-WTC, HOB-WTC suspended, planned work, a muted elevator notice) while Journal Square – 33rd Street stays clean for the reels; the sample schedule goes through the real importer from a page made in code, so it is PATH's shape; the demo's station, line and favorites are never stored. Found on the way: `-widgetPreviewLive YES` did nothing, since a launch argument arrives as text; it is read as a word now. → [Demo](../process/demo.md), [UI tests › Launch arguments](../process/ui-tests.md#launch-arguments)
- <a id="d-20261218-02"></a>**Pictures of the app may be taken and compared without asking each time (FolledoUI's open item O10).** The owner, 2026-12-18: allowed taking pictures and comparing them without asking. It covers `scripts/shots.sh` and the before-and-after comparisons of the FolledoUI move; the UI tests still run only when the owner says (root rule 3). → [Demo](../process/demo.md#pictures-scriptsshotssh), [FolledoUI move › Proving it looks the same](../process/folledoui-migration.md#proving-it-looks-the-same)

## 2026-12-09

- <a id="d-20261209-02"></a>**`samuelfolledo.com/apps/pathglance/` is the portfolio site's app page; this repo uploads only the files under it** (a handoff from the site repo, after the site renamed its `/projects/` pages to `/apps/`). Replaces [d-20261129-72](#d-20261129-72). The site repo owns the page at `/apps/pathglance/` itself and the rest of the site. This repo owns `privacy.html`, `support.html`, `releases.json` and the other `landing/` files, which `build_release.sh` still uploads, skipping `index.html` (commit 73e4674; the skip also keeps `--delete` from removing the site's page). A new version or TestFlight link reaches the site through `scripts/site_handoff.sh`, which prints the command for the site repo; this repo still never edits the site repo. → [Releases](../process/releases.md#who-changes-what-on-the-site)

## 2026-12-02

### Later the same day: the owner's answers, eight presets, the rest of the headers

- <a id="d-20261202-15"></a>**The lock screen pictures are from the owner's second photo** (2026-12-02, no notifications). → [Listing](../process/app-store-listing.md#screenshots)

## 2026-11-30

*Second round of feedback on TestFlight build 2, after the owner saw the three widgets on a real lock screen. All built; none of it seen on a lock screen yet.*

- <a id="d-20261130-13"></a>No terms of service page: a free app with no accounts is covered by Apple's standard licence, which the support page now says. **My recommendation, not asked for by the owner.** → [Releases](../process/releases.md)
- <a id="d-20261130-14"></a>An App Store listing is drafted: name, subtitle, description, keywords, review notes. → [App Store listing](../process/app-store-listing.md)

## 2026-11-29 (evening)

### Faults found by reading the code (third pass)

*Two reviews of the code (a lead engineer's and a tester's who tries to break things) listed faults. These are the ones that were bugs and not choices. All fixed with a test each; none seen on a real lock screen.*

- <a id="d-20261129-32"></a>The release script stops on uncommitted changes or a branch other than main, runs the unit tests before archiving, and keeps the build number once Apple has the build. → [Releases](../process/releases.md#running-it)

### Settings, schedules and wording (same feedback, second pass)

- <a id="d-20261129-50"></a>The landing page shows the build with the version ("1.0 (2)"), set by the release script, and Settings reads both from the app itself. → [Releases](../process/releases.md)
- <a id="d-20261129-51"></a>The site says what the app does today: location is asked for from the station list, there are three widgets, and Inline sits above the clock. The privacy page says the widgets read location and what "Always" adds, and names Apple's opt-in statistics. → [Releases](../process/releases.md)

## 2026-11-29

- <a id="d-20261129-55"></a>Tests that change stored preferences or App Group files run one at a time under one suite (`StoredState`) and put back what they found. → [Running the tests](../process/ui-tests.md)
- <a id="d-20261129-62"></a>The site folder is `pathglance`, no dash: `samuelfolledo.com/apps/pathglance/` and `/projects/pathglance/`. → [Releases](../process/releases.md#the-site)
- <a id="d-20261129-63"></a>In-page links on the landing page stop below the sticky header (`scroll-padding-top`), the fix the site and the LT Pickleball Helper page have. → [Releases](../process/releases.md#the-site)
- <a id="d-20261129-66"></a>First TestFlight build, 1.0 (1), uploaded and tagged `v1.0-build.1`; the landing page is live at `samuelfolledo.com/apps/pathglance/`. → [Releases](../process/releases.md)
- <a id="d-20261129-72"></a>**Replaced** by [d-20261209-02](#d-20261209-02). Who changes what on samuelfolledo.com, confirmed by the owner. This repo owns `/apps/pathglance/` (`landing/`, uploaded by `build_release.sh`); the site repo owns everything else, including the project card at `/projects/pathglance/`. This repo never edits the site repo: `scripts/site_handoff.sh` prints the command for it. → [Releases](../process/releases.md#who-changes-what-on-the-site)
- <a id="d-20261129-73"></a>The landing page is restyled to the site's theme, as the LT Pickleball Helper page was: same fonts and tokens, the site's header, the shared light and dark switch, a link back to the project page. PATH blue stays as the app's own colour on buttons and marks; the header keeps the site's accent. Not deployed. → [Releases](../process/releases.md#the-site)
