# FolledoUI migration: decisions, questions and where to resume

> **Status:** the working doc for PathGlance's move onto FolledoUI (written 2026-12-18). It sits beside [folledoui-migration.md](folledoui-migration.md), the plan (steps P0–P8). **The session that runs the move updates this doc as it goes**: what it decided and why, the answers it brings back, and where things stand. Samuel reviews it afterwards. **FolledoUI's session may edit this doc and the plan** (never PathGlance's code or other docs).
> **Ticket:** iOS-69, phase 4 of sub-epic Sub-17 on UsualSpots' Notion board. The same pattern as UsualSpots' move: `usualspots/docs/planning/plans/folledoui-migration-session.md`.
> **Deleted when the move is done**, together with the plan: see [When the move is done](#when-the-move-is-done-move-everything-then-delete).

## Summary

- **Separate sessions** (Samuel, 2026-12-18; he may change his mind): FolledoUI's session builds the package and gives this one context, suggestions and answers; **PathGlance's own session does the move by itself**, from the plan and this doc.
- **P0 now, P1 after UsualSpots' M14.** The "before" pictures need nothing from FolledoUI, and pictures taken later could already hold UI changes. Every other step waits until UsualSpots' move is done.
- **Pictures and comparisons for this move run without asking** (O10, allowed 2026-12-18). Nothing else about root rule 3 changes.
- **Pieces move looking exactly as they do today.** Samuel's UI changes land after each family has moved unchanged, as their own commits with before and after pictures.
- **PathGlance proves Skip.** UsualSpots' Android moves to Skip only after PathGlance runs on Android with it. The app goes through Skip; the widgets are written for Android natively ([Android with Skip](#android-with-skip-what-we-learn)).
- **A missing piece is asked for, never built here**: the session tells Samuel what to ask FolledoUI's session.
- **Commits only when Samuel asks** (root rule 2).

## Contents

- [Decided 2026-12-18](#decided-2026-12-18)
- [Sessions: who does what](#sessions-who-does-what)
- [Decided by FolledoUI's session](#decided-by-folledouis-session)
- [Questions for FolledoUI's session](#questions-for-folledouis-session)
- [Android with Skip: what we learn](#android-with-skip-what-we-learn)
- [Where to resume](#where-to-resume)
- [When the move is done: move everything, then delete](#when-the-move-is-done-move-everything-then-delete)

## Decided 2026-12-18

Samuel's decisions, given to this session and to FolledoUI's on 2026-12-18 (decision [d-20261218-04](../decisions/shared.md#d-20261218-04)):

1. **Separate sessions for now.** FolledoUI's session builds the package and gives context, suggestions and answers; this repo's session does PathGlance's move by itself, with a plan and this working doc, as UsualSpots does. FolledoUI's session may edit those two docs; PathGlance's code is this repo's sessions' only.
2. **P1 waits until UsualSpots' migration is done** (its step M14, about Thu 2027-01-14 on UsualSpots' timeline). Written into the plan's steps and timeline.
3. **P0 now.** It needs nothing from FolledoUI. Pictures and comparisons for this move run without asking (FolledoUI's open item O10).
4. **FolledoUI's session decides its open items O1–O10.** This session reads its decisions from `FolledoUI/docs/plan/foundation-plan.md` (§22, Open items) and copies them into [the table below](#decided-by-folledouis-session); it does not ask Samuel.
5. **Pieces move looking exactly as they do today.** UI changes come after each family has moved unchanged, as their own commits with before and after pictures.
6. **PathGlance proves Skip.** UsualSpots' Android moves to Skip (its web stays Flutter) only after PathGlance confirms Skip works. What is learned about building and running PathGlance on Android goes in [Android with Skip](#android-with-skip-what-we-learn), so UsualSpots can follow it.
7. **If FolledoUI is missing something, this session tells Samuel what to ask FolledoUI's session**, and builds nothing of it here. The list is in the plan's [gaps](folledoui-migration.md#gaps-found-in-folledouis-plan) and [below](#questions-for-folledouis-session).
8. **The migration docs are kept up to date as the work goes; commits only when Samuel asks.**
9. **S1, the Android proof's scope** (asked in this session, answered 2026-12-18): Skip covers the whole app; the widgets are written for Android natively. Android has no lock screen widgets on most phones, so they become home screen widgets drawn with Jetpack Glance in the Skip project's Kotlin side, reusing the rules in `Shared/` if Skip converts them. Not tried yet.

## Sessions: who does what

| Session | Its repo, and the only one it edits | What it does | How Samuel hears from it |
|---|---|---|---|
| **FolledoUI** | `StreamCodes/FolledoUI`, plus this repo's two move docs (this one and the plan) | builds the releases; decides O1–O10 in its plan; gives this session context, suggestions and answers; takes a gap this session finds | its replies, its plan's open items, `FolledoUI/docs/progress.md` |
| **UsualSpots migration** | `StreamCodes/usualspots` | its M0–M14; finishes before PathGlance's P1 | its own working doc |
| **PathGlance migration** (this repo) | `StreamCodes/PathSchedule` | P0 now; P1–P8 after UsualSpots' M14; the Android proof; keeps this doc and the plan up to date; commits only when Samuel asks | this doc, the plan's step notes, `todos.md` |

**Order:** both apps' "before" pictures first (UsualSpots M0–M1, PathGlance P0); then UsualSpots moves each family as FolledoUI tags it, through M14; then PathGlance, P1–P8; then PathGlance on Android. FolledoUI's `0.2.0-a` (the tabs and tab bar, which only PathGlance needs) no longer has to come early; it has to land before PathGlance's P6.

## Decided by FolledoUI's session

Copied from `FolledoUI/docs/plan/foundation-plan.md` → §22 Open items as FolledoUI's session decides each. Samuel reviews each one (✓ in the last column, or a note). **As read on 2026-12-18 the plan still lists picks only, no decisions**, except O10, which Samuel allowed.

| # | Item | Decision | Why | When | Samuel's review |
|---|---|---|---|---|---|
| O1 | When FolledoUI's tests are written | pick: moved-unchanged pieces get tests and snapshots in the same change | | | |
| O2 | Spacing: scale only, or "for" names too | pick: keep both (PathGlance overrides `contentSide` and `underHeader`) | | | |
| O3 | How localized words get in | pick: `UI.Words`, the app bridges once (PathGlance has no String Catalog: literals show as written) | | | |
| O4 | `UI.Custom`'s second parameter | pick: a layout context (mode, room, isWide) | | | |
| O5 | JDK in the shell profile | not needed | | | |
| O6 | The Xcode and sosumi MCPs | needs Samuel's own OK (Claude Code's settings) | | | |
| O7 | `.destructive` or `.danger` | pick: `.destructive` | | | |
| O8 | `#if SKIP` or `os(Android)` | pick: `#if SKIP` only | | | |
| O9 | Release shape | pick: 0.1.0 = foundation + Row, Section, Header, Button; Sheet, Popup, Alert in 0.1.1 | | | |
| O10 | Pictures and comparisons without asking | **allowed for the FolledoUI moves** (Samuel, 2026-12-18): P0's baseline and every step's comparison | the move is proved by pictures | 2026-12-18 | |

## Questions for FolledoUI's session

What PathGlance needs that FolledoUI's plan doesn't name yet. Samuel brings each to FolledoUI's session; nothing is built here. The full list with context is the plan's [gaps](folledoui-migration.md#gaps-found-in-folledouis-plan):

1. A choice row whose label is the app's own view (each font drawn in itself).
2. Reading the height: the tall pinned part released in a compact height.
3. One top padding and its shares (`TopPadding`), and page sides beside the sensor housing (`PageSides`).
4. The motion scale by how much changes (`Theme.Motion.duration(changes:)`).
5. `.portraitOnly`'s name for an app that turns but never goes wide.
6. The custom header as a share of Apple's soft edge (`HeaderProfile`, measured 2026-12-15) and its 50–150% slider: the handoff was updated after FolledoUI last read it ([handoff](../shared/folledoui-handoff.md)).
7. What an app must change in its own code for Skip (FolledoUI's plan §20), and what FolledoUI's `skip-proof` learned, before the Android proof starts.

## Android with Skip: what we learn

Written so UsualSpots can follow it. Nothing tried yet (2026-12-18). Fill in as the proof runs:

1. **Scope (S1, decided 2026-12-18):** the app's three tabs through Skip; the widgets written for Android in Kotlin with Jetpack Glance, as home screen widgets.
2. **Setup:** to fill in (Skip version, JDK, Android Studio, the emulator, the commands).
3. **What had to change in PathGlance's code for Skip:** to fill in, with each change's reason.
4. **What Skip could not do, and the workaround:** to fill in.
5. **The widgets on Android:** whether the `Shared/` rules could be called from the Kotlin widget, or had to be written again.
6. **Build and run times; how it was tested:** to fill in.

## Where to resume

Written for the next session, which may not have the earlier conversation.

**The repo on 2026-12-18:** branch `main`. **P0, part done:** demo mode is built ([demo](demo.md), decision [release d-20261218-01](../decisions/release.md#d-20261218-01)): `-fixedNow`, `-clockRuns`, `-offlineFeed`, `-forceLandscape` and `-demo YES` (Wed 2026-12-16 8:14 AM, sample schedule, live trains and five issues), each read by a plain type with unit tests; `scripts/shots.sh` takes 19 scenes light and dark, upright and on its side, into `~/Library/Caches/PathGlance/shots/`; 16 baseline pictures are kept in [`visuals/demo-baseline-2026-12-18/`](../visuals/demo-baseline-2026-12-18/README.md). Two runs compared: 4 of 6 scenes identical to the byte, the other two differing only on a sheet's glass close button by a few levels of 255. **Left of P0:** the masks file and the comparison script (`compare-shots.swift` from UsualSpots), the baseline recorded twice with the noise written down, the tag `pg-pre-folledoui`, and `StationMenu` and `StationChoice` moved to `Features/`. P1 has not started and waits for UsualSpots' M14.

**2026-12-20:** the `trains-date` scene ("Go to date") now stands at the real today at 8:14 AM, so it changes each run: **leave it out of the before-and-after comparison** (or mask it whole) ([demo](demo.md#go-to-date-stands-at-today)).

**Read first:** this doc, then [the plan](folledoui-migration.md), then the [FolledoUI handoff](../shared/folledoui-handoff.md), then `FolledoUI/HANDOFF.md` and `FolledoUI/docs/progress.md` for where the package stands.

**After the move, before anything else** ([`todos.md`](../todos.md) → "After the FolledoUI migration"): re-check round 30's open questions H1, H2 and L1; then the two bugs Samuel wants fixed; then the older decisions M1–M9 on the design page's Review tab.

**Standing rules** (root `CLAUDE.md`): stage named paths only; no UI tests except this move's pictures (O10); unit tests and coverage pass after every step; every decision dated and written twice; commit and push only when asked; never edit FolledoUI or UsualSpots from here.

## When the move is done: move everything, then delete

When P8 is done and Samuel has approved it, the session:

1. **Moves each decision to the doc that owns it**, ending "(decided YYYY-MM-DD)": the plan's [Docs to update after the move](folledoui-migration.md#docs-to-update-after-the-move) lists where. O1–O10's outcomes stay in FolledoUI's docs, linked.
2. **Moves leftovers**: what's left → [`todos.md`](../todos.md); the Android notes → [`port/README.md`](../port/README.md) (and a copy offered to UsualSpots' session through Samuel).
3. **Deletes** the plan and this doc and their rows in [`process/README.md`](README.md), then runs `scripts/check_docs.py`.
