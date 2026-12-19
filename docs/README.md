# PathGlance docs

Everything written down about PathGlance lives in this folder: how each screen behaves, the pieces screens share, how a release goes out, and what is left to do. The only docs outside it are the repo [`README.md`](../README.md) and the comments beside the code.

The app is small, so there are no tickets and no board: open work is one checklist, [`todos.md`](todos.md).

## How to use these docs (for an AI agent)

Start with the doc that owns the thing you are about to touch, then read why it is that way.

| Your task | Read first | Then |
|---|---|---|
| Changing a screen | that tab's doc, `app/<tab>.md` ([Trains](app/trains.md), [Issues](app/issues.md), [Widget and Settings](app/widget.md)) | that screen's decisions, `decisions/<screen>.md` |
| Changing shared UI or data (headers, sheets, popovers, rows, colours, the live feed, the schedule) | [`shared/ui.md`](shared/ui.md) or [`shared/data.md`](shared/data.md) | [`decisions/shared.md`](decisions/shared.md) |
| Wording or naming something | [`glossary.md`](glossary.md): the docs and the app say "schedule" and "issues" | |
| Adding or moving code, or testing | [`process/testing.md`](process/testing.md): a view file only draws, what decides is a plain type in a file of its own with unit tests | [`process/ui-tests.md`](process/ui-tests.md) for running them |
| Building the app on Android or the web | [`port/README.md`](port/README.md): the reading order, what is iOS-only, a module split, the tests to port first | the rule pages under `shared/` it sends you to |
| Releasing | [`process/releases.md`](process/releases.md) | [`decisions/release.md`](decisions/release.md) |
| Finding what is open | [`todos.md`](todos.md) | |
| Testing on a real phone; finding what the app only guesses | [`watchlist.md`](watchlist.md) | tick what you confirm, with the date |
| Finding why something is the way it is | the index, [`decisions/README.md`](decisions/README.md) | the entry it links to; a row marked `replaced` links to the decision that took its place |

**The rule for a decision.** Every decision is dated and recorded twice: as one bullet in the screen's file under `decisions/`, and as one row in the index, `decisions/README.md`. Both go in the same change that rewrites the owning doc under `app/` or `shared/`. The owning doc says how it works now and wins when the two disagree.

## What's where

| Folder or file | What's in it | Read it when… | Changes when… |
|---|---|---|---|
| [`app/`](app/README.md) | How the app behaves **now**, one doc per tab, laid out like the screen | you want to know what a screen does and why | a decision about that screen is made |
| [`shared/`](shared/README.md) | Things used from more than one screen: the sheet, popovers, guides, rows, colours, and where the data comes from | a screen's doc links you here | a shared rule changes |
| [`port/`](port/README.md) | What a port to Android or the web needs on top of `app/` and `shared/`: the reading order, what is iOS-only and what stands in for it, a module split, the conformance tests | you are building the app again somewhere else | a rule page is added, a test is renamed, or a platform is chosen |
| [`glossary.md`](glossary.md) | The words used in the app and in code, and the one meaning of each | a name is unclear, or you are about to name something | a term is added or settled |
| [`process/`](process/README.md) | How a build reaches TestFlight and the site, and how the tests are run | you are about to release or test | the way we work changes |
| [`visuals/`](visuals/README.md) | Where the pictures are: icons, header options, tab ideas, wireframes | you would rather see it than read it | a design round is published |
| [`todos.md`](todos.md) | Open work and progress, as one dated checklist: open lines are what is left, ticked lines are what is done | you want to know what is left or what was finished | work starts, is decided, or is done |
| [`decisions/`](decisions/README.md) | Every decision, dated: one file per screen (Trains, Issues, Widget, Settings, Shared, Release) and an index, `decisions/README.md`, with one row per decision and its status | you want to know what was decided, when, and whether it still stands | a decision is made |
| [`watchlist.md`](watchlist.md) | The decisions to keep in mind, one line each, and every guess the app makes or fix nobody has seen on a phone, as a checklist to confirm | you are about to test on a real phone, during a real outage or holiday, or want the short list of what matters | a decision is made; a guess is added, confirmed or found wrong |
| [`ideas.md`](ideas.md) | Ideas nobody has agreed to yet | you have an idea, or want to see what has been floated | an idea is raised, agreed or turned down |

## Where does it go?

| You have… | Put it in… | Format |
|---|---|---|
| A decision about how a tab behaves | that tab's doc in `app/`; rewrite the section to say how it works now | ends with `(decided YYYY-MM-DD)`; say why in a clause |
| A rule used on more than one screen | `shared/ui.md` or `shared/data.md` | same |
| Something to do | `todos.md` | one dated checkbox line |
| An idea not agreed yet | `ideas.md` | one dated line |
| A guess the app makes, or a fix not seen on a phone | `watchlist.md` | a checkbox with what it assumes, where it shows, how it could be wrong, how to check |
| Any decision, once made | its owning doc, plus an entry in the screen's file under `decisions/` and one row in `decisions/README.md` | dated, with a link |
| Something not decided yet | "Open questions" at the end of the doc that will own it, and a line in `todos.md` | the options, and the pick if there is one |
| A rule a port must follow (inputs, outputs, examples) | the rule page under `shared/` that owns it (`rules-trains.md`, `rules-issues.md`, `rules-widgets.md`, `presets-and-settings.md`, `data-sources.md`, `storage.md`, `time-and-days.md`) | language-neutral, with a worked example that names its unit test |
| A new word, or two words for one thing | `glossary.md` | one row |
| A step in releasing or testing | `process/` | numbered steps |

## How these docs work

- **One home per decision.** A tab's doc owns the decisions about that tab. Something reached from several places (the sheet, a guide, a row) lives in `shared/`; screens link to it instead of repeating it.
- **Laid out like the screen.** Sections follow the screen from the top, then down. Moving something on screen moves its section in the doc.
- **Every doc starts with a summary** of its key decisions, then the sections.
- **Each decision is dated** `(decided 2026-11-23)` so you can tell what is recent. A date is the day the decision was written down here, not necessarily the day it was first built.
- **Names are the real ones in code** (`TrainsView`, `Guide`, `WidgetPreset`), so docs and code can be searched together.
- **Names are checked by a script.** `scripts/check_docs.py` lists every backticked name and path in these docs that the code no longer has; run it after a rename ([Testing](process/testing.md)).
- **Only what the code confirms.** Anything still being chosen is under "Open questions", not written as if it were built. A statement that could not be checked is marked "Not verified:".

## Contents

- **[The app](app/README.md)**: [Trains](app/trains.md) · [Issues](app/issues.md) · [Widget and Settings](app/widget.md) · [Settings, row by row](app/settings.md) · [Welcome note and guides](app/welcome-and-guides.md) · [Loading screen](app/loading.md)
- **[Shared](shared/README.md)**: [UI](shared/ui.md) · [Tokens](shared/tokens.md) · [Components](shared/components.md) · [FolledoUI handoff](shared/folledoui-handoff.md) · [Data](shared/data.md) · [Data sources](shared/data-sources.md) · [Storage](shared/storage.md) · [Time and days](shared/time-and-days.md) · [Train rules](shared/rules-trains.md) · [Issue rules](shared/rules-issues.md) · [Widget rules](shared/rules-widgets.md) · [Lock screen metrics](shared/lock-screen-metrics.md) · [Presets and settings](shared/presets-and-settings.md)
- **[Porting](port/README.md)**: [Platforms](port/platforms.md) · [Modules](port/modules.md) · [Conformance](port/conformance.md)
- [Glossary](glossary.md)
- **[Process](process/README.md)**: [Releases](process/releases.md) · [Where logic lives and how it is tested](process/testing.md) · [UI tests](process/ui-tests.md) · [Demo: recording videos and pictures](process/demo.md) · [App Store listing](process/app-store-listing.md) · [Asking the Port Authority](process/port-authority-email.md)
- [Visuals](visuals/README.md)
- [TODOs and progress](todos.md) · [Watchlist: key decisions and guesses to verify](watchlist.md) · [Ideas](ideas.md)
- **[Decisions](decisions/README.md)**: [Trains](decisions/trains.md) · [Issues](decisions/issues.md) · [Widget](decisions/widget.md) · [Settings](decisions/settings.md) · [Shared](decisions/shared.md) · [Release](decisions/release.md)
