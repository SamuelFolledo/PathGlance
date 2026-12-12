# Porting PathGlance

> **Code:** none. This folder only points at the docs that describe the iPhone app, and adds what is particular to building it again on Android or the web.

## Summary

- **The app is specified in `app/` and `shared/`, not here.** Those pages say what the app does in terms of inputs, outputs and examples, with no Swift needed to follow them. This folder holds only what a port needs on top: the reading order, what is iOS-only and what stands in for it, a module split, and the tests to port first. (written 2026-12-04)
- **The unit tests are the conformance suite.** Every rule page names the tests its examples come from. A port is right when the same inputs give the same outputs. [Conformance](conformance.md) lists them by rule, in the order to port them.
- **Two things do not carry over as they are**: the lock screen widgets (WidgetKit) and the storage the app shares with them (an App Group). [Platforms](platforms.md) says what each does for the rider, so a port can choose its own means.
- **Nothing in the docs or the code records PATH's permission to read its pages.** The three addresses the app reads are the data behind PATH's own web pages, not a published API. See [Open questions for PATH](#open-questions-for-path).

## Pages in this folder

| Page | What's in it |
|---|---|
| [Platforms](platforms.md) | Everything iOS-only, what it does for the rider, and what Android and the web need in its place |
| [Modules](modules.md) | A module split for a port, what depends on what, and the order to build in |
| [Conformance](conformance.md) | The unit tests to port first, by rule, with the fixtures they need |

## Reading order

Read in this order; each page is written to stand without the Swift.

| Step | Read | You come away with |
|---|---|---|
| 1 | [Glossary](../glossary.md), [The app](../app/README.md) | The words, the three tabs, the shell |
| 2 | [Time and days](../shared/time-and-days.md) | New York time, day types, holidays, the 13 stations, the lines |
| 3 | [Data sources](../shared/data-sources.md), [Data](../shared/data.md) | The three addresses, each answer field by field, the schedule import, refresh and staleness |
| 4 | [Storage](../shared/storage.md) | Every stored key and file, with its shape |
| 5 | [Train rules](../shared/rules-trains.md), [Issue rules](../shared/rules-issues.md) | The train list, live against scheduled, issues, banners |
| 6 | [Widget rules](../shared/rules-widgets.md), [Presets and settings](../shared/presets-and-settings.md) | What each widget shape writes and how it is fitted; every preset and setting |
| 7 | [Tokens](../shared/tokens.md), [Components](../shared/components.md), [UI](../shared/ui.md) | Colours, type, spacing, motion; every shared component |
| 8 | [Trains](../app/trains.md), [Issues](../app/issues.md), [Widget](../app/widget.md), [Settings](../app/settings.md), [Welcome note and guides](../app/welcome-and-guides.md) | Each screen top to bottom: states, touches, words, spoken labels |
| 9 | [Platforms](platforms.md), [Modules](modules.md), [Conformance](conformance.md) | What to replace, how to split the work, what to test first |

Why something is the way it is: the index of decisions, [`decisions/README.md`](../decisions/README.md).

## How the docs mark what they know

- **A rule with an example names its test**, as `file / suite / test`. The example's numbers are the test's.
- **"Not verified:"** marks a statement that was not checked against the code or a device. Treat it as a question, not a fact. The largest groups:
	- the system's own values (system colours, text style sizes, the blur of the system's material), given from Apple's published tables and not measured on iOS 26;
	- sizes assumed for phones narrower than 430 points (the 145 by 57 Rectangle room, the 57-point circle), which are the share of the slot measured on one 440-point phone applied to another slot (`LockScreenRoom`, 2026-12-11; 144 by 56 and 56 until then);
	- the shape of PATH's real schedule page beyond what the importer depends on: the samples are the test fixture's.
- **Where a doc and the code disagree, the code is right** and the doc is to be fixed. The docs were checked against the code on 2026-12-04 at commit `8d0fb74`.

## What a port may leave out

- The preset strip drawn at lock screen size, and the header fade, are there because the phone's lock screen and its glass look are. A port keeps what they are for: every change to a look is seen at once in a preview that stays in view, and what scrolls is never cut off by a solid bar.
- The debug-only rows and launch arguments ([UI tests](../process/ui-tests.md#launch-arguments)).
- The store check ([Platforms](platforms.md#the-store-check)), unless the port also hides its tip links in one channel.
- `useRealtime`: the stored switch exists and the widgets read it, but nothing in the app writes it ([Storage](../shared/storage.md)).

## Open questions for PATH

The email itself is not written here; it is an open line in [todos](../todos.md) ("Email PATH about what the app cannot learn from its pages"). What the docs already hold that belongs in it:

| Question | Where it is written down |
|---|---|
| May the app read the three addresses at all, and at what rate? None is a documented API | [Data sources](../shared/data-sources.md#if-path-changes-something), [Data](../shared/data.md) |
| Do holidays run a weekend schedule or a special one, and is a holiday kept on the day it is observed? | [Time and days](../shared/time-and-days.md#open-questions), [todos](../todos.md) |
| Is there any field that says a line is suspended? The app reads it from the wording of an issue, and infers "No live trains" from an absence | [Data](../shared/data.md), [Issue rules](../shared/rules-issues.md) |
| Are the word lists the app reads issue kinds and sizes from right? None has been checked with PATH | [Issue rules](../shared/rules-issues.md), [todos](../todos.md) |
| PATH's reply, when there is one, goes in the review notes | [App Store listing](../process/app-store-listing.md) |

A web port raises one more, for PATH or for whoever hosts it: a page in a browser can only read PATH's addresses if PATH's servers allow it. Not verified: whether they do. If they do not, the web port needs a small server of its own to fetch on the browser's behalf, and that server then makes every request, which changes what "at what rate" means.

## Open questions

- **Which platform first.** Nothing here chooses between Android and the web.
- **One shared core or two ports.** [Modules](modules.md#one-core-or-two) gives the options.
