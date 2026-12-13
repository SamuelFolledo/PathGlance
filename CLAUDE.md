# CLAUDE.md — PathGlance

An iPhone app (SwiftUI + WidgetKit): PATH trains on the lock screen and in three tabs. This file holds the standing rules. **Read only what your task needs** (the table under the rules), and the `CLAUDE.md` of each folder you touch: each is short and says what bites there.

Protocols live in these `CLAUDE.md` files. Decisions and how things work live in [`docs/`](docs/README.md); link to them, never copy them here.

## Standing rules (every task)

1. **The tree is shared.** Another session may be working here at the same time. Stage files by path, never `git add -A` or `git add .`. Leave `marketing/`, `landing/` and `.claude/` alone unless that is your task: they belong to other workstreams. If a push is rejected, `git pull --rebase --autostash` and say what happened.
2. **Commit and push only when asked.** Commit messages are plain sentences saying what the app now does.
3. **No UI tests unless the owner says.** Keep `PathGlanceUITests/` compiling and matching the behaviour you changed, and list by name the tests the owner should run.
4. **Unit tests pass and `scripts/coverage.py` passes** (85% for every logic file) before a change is done, with a clean build and no warnings of ours in the app and the widget.
5. **A file either draws or decides.** Anything that counts, picks, orders, words or measures is a plain type in a file of its own, with unit tests. → [`docs/process/testing.md`](docs/process/testing.md)
6. **Words.** "schedule", never "timetable"; "issues", never "alerts"; the coloured notices above the train list are "banners", never "strips". → [`docs/glossary.md`](docs/glossary.md)
7. **No release and no TestFlight upload without the owner's go-ahead.** Do not run `scripts/build_release.sh` on your own. Never read, edit or stage `scripts/release.local.env`.
8. **Every decision is dated and written twice**, in the same change as the code: the owning doc under `docs/app/` or `docs/shared/` says how it works now, and `docs/decisions/` records it with an index row. A replaced decision is marked and linked.
9. **Say what was checked and how**: a picture you looked at, a unit test, or "not verified". A guess the app makes, or a fix nobody has seen on a phone, goes in [`docs/watchlist.md`](docs/watchlist.md).
10. **Design pages** (the wireframe canvas, review pages, published artifacts) are kept by the owner's assistant, not from this repo: do not create or edit them from app work.
11. **Ticket ids in code.** `TODO: iOS-69` marks what changes when this app adopts FolledoUI; `TODO: iOS-65` marks FolledoUI's own rules and boundary. Keep them where you touch such code, and add one where you build something the package will own.
12. **Nothing of the project goes to an outside service**, and nothing outside this repo is edited (the `usualspots` repo beside it is read-only reference).

## What to read, by task

| Your task | Read |
|---|---|
| Anything | [`docs/README.md`](docs/README.md): where every doc is and how they are kept |
| A screen | that tab's doc in [`docs/app/`](docs/app/README.md), then its file in [`docs/decisions/`](docs/decisions/README.md); [`PathGlance/Features/CLAUDE.md`](PathGlance/Features/CLAUDE.md) |
| A shared piece of UI, a colour, a spacing | [`docs/shared/ui.md`](docs/shared/ui.md), [`components.md`](docs/shared/components.md), [`tokens.md`](docs/shared/tokens.md); [`PathGlance/DesignSystem/CLAUDE.md`](PathGlance/DesignSystem/CLAUDE.md); the FolledoUI rules below |
| Data, feeds, storage, time | [`docs/shared/data.md`](docs/shared/data.md) and the rule pages it links; [`Shared/CLAUDE.md`](Shared/CLAUDE.md), [`PathGlance/Data/CLAUDE.md`](PathGlance/Data/CLAUDE.md) |
| The widgets | [`docs/app/widget.md`](docs/app/widget.md), [`docs/shared/rules-widgets.md`](docs/shared/rules-widgets.md); [`PathGlanceWidget/CLAUDE.md`](PathGlanceWidget/CLAUDE.md) |
| Tests | [`docs/process/testing.md`](docs/process/testing.md), [`docs/process/ui-tests.md`](docs/process/ui-tests.md); [`PathGlanceTests/CLAUDE.md`](PathGlanceTests/CLAUDE.md), [`PathGlanceUITests/CLAUDE.md`](PathGlanceUITests/CLAUDE.md) |
| A release, the store listing | [`docs/process/releases.md`](docs/process/releases.md); [`scripts/CLAUDE.md`](scripts/CLAUDE.md) |
| What is open; what is a guess still to be checked | [`docs/todos.md`](docs/todos.md); [`docs/watchlist.md`](docs/watchlist.md) |
| Writing docs | [`docs/CLAUDE.md`](docs/CLAUDE.md) |

`marketing/` and `landing/` are owned by another workstream: do not edit them from app work.

## The UI is moving into a shared package: FolledoUI

PathGlance and UsualSpots (the `usualspots` repo next to this one) are moving their UI into **FolledoUI**, one private Swift package both apps pin by version (decided 2026-12-05; named 2026-12-06). It is not built yet; **PathGlance's App Store release waits for it** (a TestFlight build may go out before).

- **The plan and what's still open**: `usualspots/docs/planning/plans/shared-ui-package.md` — five phases; phase 4 (ticket iOS-69 on UsualSpots' Notion board, sub-epic Sub-17) is PathGlance adopting it.
- **What's decided**: `usualspots/docs/shared/ui/ui-factory.md` → "Shared with PathGlance — FolledoUI".
- **Drawings**: the UsualSpots wireframe canvas, Review page, row "Shared UI package — FolledoUI".
- **What PathGlance built and decided for it** (rules, default numbers, overrides, landscape and iPad): [`docs/shared/folledoui-handoff.md`](docs/shared/folledoui-handoff.md).

Until then, in this repo:

1. **Before building any piece of UI, look for it in UsualSpots** (`app/ios/UsualSpots/UsualSpots/Shared/DesignSystem/`, its catalog `docs/shared/ui/ui-catalog.md`). If it exists there, match its shape and name, so the move is a swap and not a rewrite; if it doesn't, say so.
2. **Keep the design system free of the app.** Nothing in `PathGlance/DesignSystem/` names a PathGlance type, a station, a line or app strings: it takes them as parameters. That is what lets HeaderFade, HoldSafeButton / HoldMark, the dependent row and the tag-flow math move up first.
3. **No toolbar code and no hand-made close button in a screen.** FolledoUI's headers will own every button in them through built-in actions (Close, Back, Done, Share, Settings, Info… with their words in every language and their VoiceOver labels). Until then, keep header buttons in the design system, never in a screen, and never with an English-only label like `AppSheet`'s "Close".
4. **UsualSpots' UI and behaviour are FolledoUI's defaults; PathGlance is where overrides are tried** (decided 2026-12-08): where PathGlance differs — accessory positions, padding, spacing — it says so in its theme, never in a screen. Not a hard rule: a PathGlance behaviour may become the default, or be added where UsualSpots hasn't decided yet — ask the owner.
5. **A look that both apps build the same way belongs in the package**, as a named variant; a look only PathGlance has (PATH blue, 16-point margins; its sheet headers were solid until 2026-12-12 and are now glass like every pinned header, which is the package's default) stays PathGlance's, set once in its theme at the app's root (decided 2026-12-08: values, where accessories and header actions sit, fonts, motion and haptics are all set there, once).
6. **Every FolledoUI view has two ways in** (decided 2026-12-08): the built-in form for the common case (a toggle row, a Close button), and an initializer that takes any content for everything else. Use the built-in when there is one; the lint will report content where a built-in fits.
7. A conflict between the two apps' ways of doing something is a question for the owner, never settled quietly.

A session that was already running when a `CLAUDE.md` was added or changed sees it only after a restart.
