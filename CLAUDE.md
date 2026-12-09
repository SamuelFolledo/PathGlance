# CLAUDE.md — PathGlance

Read [`README.md`](README.md) and [`docs/README.md`](docs/README.md) first; decisions are in [`docs/decisions/`](docs/decisions/README.md).

## The UI is moving into a shared package: FolledoUI

PathGlance and UsualSpots (the `usualspots` repo next to this one) are moving their UI into **FolledoUI**, one private Swift package both apps pin by version (decided 2026-12-05; named 2026-12-06). It is not built yet; **PathGlance's App Store release waits for it** (a TestFlight build may go out before).

- **The plan and what's still open**: `usualspots/docs/planning/plans/shared-ui-package.md` — five phases; phase 4 (ticket iOS-69 on UsualSpots' Notion board, sub-epic Sub-17) is PathGlance adopting it.
- **What's decided**: `usualspots/docs/shared/ui/ui-factory.md` → "Shared with PathGlance — FolledoUI".
- **Drawings**: the UsualSpots wireframe canvas, Review page, row "Shared UI package — FolledoUI".

Until then, in this repo:

1. **Before building any piece of UI, look for it in UsualSpots** (`app/ios/UsualSpots/UsualSpots/Shared/DesignSystem/`, its catalog `docs/shared/ui/ui-catalog.md`). If it exists there, match its shape and name, so the move is a swap and not a rewrite; if it doesn't, say so.
2. **Keep the design system free of the app.** Nothing in `PathGlance/DesignSystem/` names a PathGlance type, a station, a line or app strings: it takes them as parameters. That is what lets HeaderFade, HoldSafeButton / HoldMark, the dependent row and the tag-flow math move up first.
3. **No toolbar code and no hand-made close button in a screen.** FolledoUI's headers will own every button in them through built-in actions (Close, Back, Done, Share, Settings, Info… with their words in every language and their VoiceOver labels). Until then, keep header buttons in the design system, never in a screen, and never with an English-only label like `AppSheet`'s "Close".
4. **UsualSpots' UI and behaviour are FolledoUI's defaults; PathGlance is where overrides are tried** (decided 2026-12-08): where PathGlance differs — accessory positions, padding, spacing — it says so in its theme, never in a screen. Not a hard rule: a PathGlance behaviour may become the default, or be added where UsualSpots hasn't decided yet — ask the owner.
5. **A look that both apps build the same way belongs in the package**, as a named variant; a look only PathGlance has (its solid sheet headers, PATH blue, 16-point margins) stays PathGlance's, set once in its theme at the app's root (decided 2026-12-08: values, where accessories and header actions sit, fonts, motion and haptics are all set there, once).
6. **Every FolledoUI view has two ways in** (decided 2026-12-08): the built-in form for the common case (a toggle row, a Close button), and an initializer that takes any content for everything else. Use the built-in when there is one; the lint will report content where a built-in fits.
7. A conflict between the two apps' ways of doing something is a question for the owner, never settled quietly.

A session that was already running when this file was added sees it only after a restart.
