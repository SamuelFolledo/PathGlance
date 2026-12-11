# docs/ — everything written down

Start at [`README.md`](README.md): it says which doc owns what and where a new thing goes.

1. **One home per decision.** The owning doc (`app/<tab>.md` or `shared/…`) says how it works **now**; `decisions/<screen>.md` records what was decided and when, with a row in `decisions/README.md`. Write all three in the same change as the code.
2. **Date everything** `(decided YYYY-MM-DD)`, the day it is written down. Mark a replaced decision and link what replaced it; never delete it.
3. **Only what the code confirms.** What could not be checked is marked "Not verified:"; what is still being chosen goes under "Open questions" and in `todos.md`.
4. **A guess the app makes, and a fix nobody has seen on a phone, go in [`watchlist.md`](watchlist.md)** as a checkbox, and are ticked with the date when confirmed.
5. **Plain sentences, real names** (`TrainsView`, `WidgetPreset`), "schedule" and "issues" ([`glossary.md`](glossary.md)); a rule a port must follow goes in a `shared/rules-*.md` page with a worked example that names its unit test.
6. **Protocols are not kept here**: a standing rule for whoever works in the repo belongs in a `CLAUDE.md`, and this folder links to it.
