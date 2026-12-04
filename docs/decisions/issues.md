# Decisions: Issues

Decisions about the Issues tab: the line tabs, the list view, an issue's sheet, the archive, and how an issue is sorted and kept.

Newest first, one bullet per decision, worded as it was written on the day. A bullet marked **Replaced** links to the decision that took its place. The index of every decision is [`README.md`](README.md); the owning doc under [`app/`](../app/README.md) or [`shared/`](../shared/README.md) says how it works now and wins when the two disagree.

## 2026-12-03

*Fourth round of feedback on the dev build. Built and seen in the simulator; not yet seen on the owner's phone.*

- <a id="d-20261203-14"></a>**An issue update's date stands above its time**, not beside it, on the Issues tab. → [Issues](../app/issues.md)

## 2026-11-29 (evening)

### Faults found by reading the code (third pass)

*Two reviews of the code (a lead engineer's and a tester's who tries to break things) listed faults. These are the ones that were bugs and not choices. All fixed with a test each; none seen on a real lock screen.*

- <a id="d-20261129-22"></a>A delay the app measured itself ends when nothing has measured it for 40 minutes, is only closed by a look at its own line, and keeps its first and latest reading, not every one. → [Issues](../app/issues.md#where-an-issue-goes-issueboard)
- <a id="d-20261129-23"></a>The issue log and the day-type log are changed under a file lock, so the app and a widget do not undo each other. The archive keeps 90 days, not 400. → [Issues](../app/issues.md#archived)
- <a id="d-20261129-24"></a>Issue kinds are read by whole words, and trains stopped or late come before a passing mention of an elevator; a heading still decides planned work and elevator notices. A line said to be fine again is not marked. → [Issues](../app/issues.md#where-an-issue-goes-issueboard)
- <a id="d-20261129-25"></a>One alert the app cannot read no longer loses the whole feed, and a damaged day-type file can no longer stop the app or a widget. → [Issues](../app/issues.md#where-an-issue-goes-issueboard)

### Settings, schedules and wording (same feedback, second pass)

- <a id="d-20261129-49"></a>An issue opened from the Issues tab can be tagged "Your line", not only "Your station". → [Issues](../app/issues.md)

## 2026-11-29

- <a id="d-20261129-79"></a>The Issues tab has a second view: a plain list of the tab's issues, newest first. A round button beside the title switches between it and the stops; the choice is remembered. Built. → [Issues](../app/issues.md#list-view)
- <a id="d-20261129-82"></a>Confirmed by the owner: an issue that names two stops is written out in full at both. → [Issues](../app/issues.md)

## 2026-11-27

- <a id="d-20261127-01"></a>Issues tab is IG's line tabs with IH-b's content: a tab per line (the two Hoboken lines share one), the line as its stops, every update written out at the stop, tap for the sheet. Unplaced issues go under "Other" on every tab; ended ones are one "Archived" row. Built. → [Issues](../app/issues.md)
- <a id="d-20261127-11"></a>Issue sheet brought to the DA drawing: no subtitle, no sort row, no bell beside the X; the time PATH puts in front of its text is dropped, since the rail shows it; the day shows only when it is not today. Built. → [Issues](../app/issues.md)

## 2026-11-26

- <a id="d-20261126-06"></a>An issue opens as design DA: tags, a time rail of PATH's updates, mute at the bottom. Built. → [Issues](../app/issues.md)

## 2026-11-25

- <a id="d-20261125-05"></a>Issues detail sheet is DA, the timeline. **Drawing only.** → will be owned by [Issues](../app/issues.md); tracked in [`todos.md`](../todos.md) **Replaced** by [An issue opens as design DA: tags, a time rail, mute at the bottom](issues.md#d-20261126-06) (2026-11-26).
