# Shared

Things used from more than one screen. A screen's doc links here instead of repeating the rule.

| Doc | What's in it |
|---|---|
| [UI](ui.md) | The sheet, popovers, guides and alerts, rows, check marks, buttons, colours, spacing |
| [Tokens](tokens.md) | Colours in light and dark, type, spacing, corners, sizes, motion, haptics and symbols, as tables |
| [Components](components.md) | Every shared component: parts, states, touches, spoken labels, motion, and the tests that pin its rules |
| [FolledoUI handoff](folledoui-handoff.md) | For the shared UI package: each reusable piece's rules, default numbers, what is PathGlance's override and what a candidate default, the owner's decisions with dates, landscape and iPad |
| [Data](data.md) | Where train times, live times, issues and day types come from |
| [Data sources](data-sources.md) | The three PATH addresses, each answer field by field, the schedule import step by step, refresh, caching and staleness |
| [Storage](storage.md) | Everything kept on the device: every preference key and every file with its shape |
| [Time and days](time-and-days.md) | New York time, day types, holidays and how a day's schedule is learned, the stations and the lines |
| [Train rules](rules-trains.md) | Building the train list, live against scheduled, marks, lines, station choice, the looks: as rules with examples |
| [Issue rules](rules-issues.md) | Issue kinds, sizes, places, wording, measured delays, banners: as rules with examples |
| [Widget rules](rules-widgets.md) | What each widget shape writes, how it is fitted, and the timeline |
| [Lock screen metrics](lock-screen-metrics.md) | What the lock screen gives the widgets on each phone, measured 2026-12-15: slots, rooms, margins, the Inline line's font, gaps, sign and widest line; points or a share |
| [Presets and settings](presets-and-settings.md) | Every preset and setting, typing a count, edits and Save, how a look is stored |

The pages from Data sources down are written so that someone who cannot read Swift can build the same behaviour; [Porting](../port/README.md) gives the order to read them in.
