# PathGlance/DesignSystem/ — tokens and shared UI

`Tokens/Theme.swift` (spacing, radius, sizes, motion, the brand colour) and `UI/<Component>/` (header fade, sheet, popovers, rows, count row, carousel, banner, tabs, tags, back-to-top, loading). All of it is on its way into the FolledoUI package: the root [`CLAUDE.md`](../../CLAUDE.md) has those rules.

1. **Nothing here names the app.** No station, line, `AppModel` feature type or app string: a component takes them as parameters. (Known debts are marked `TODO: iOS-69`.)
2. **Look in UsualSpots first** (`usualspots/app/ios/UsualSpots/UsualSpots/Shared/DesignSystem/`, catalog `docs/shared/ui/ui-catalog.md`): match its shape and name if the piece exists there, and say so if it does not.
3. **A component's arithmetic sits beside it in a plain file** (`SheetMetrics.swift` beside `AppSheet.swift`, `HeaderFadeStyle.swift` beside `HeaderFade.swift`, `CountEntry.swift` beside `CountRow.swift`) and is unit-tested. The view file only draws.
4. **Numbers are tokens.** A screen never has its own padding or duration; a new one is added to `Theme` and to [`docs/shared/tokens.md`](../../docs/shared/tokens.md). The vertical padding under a header is `Theme.Spacing.underHeader`.
5. **Header buttons and close buttons live here, never in a screen**, and never with an English-only label.
6. **Public API only** in the header fade: no private classes or filters.

Detail: [`docs/shared/components.md`](../../docs/shared/components.md) (every component, number by number), [`docs/shared/ui.md`](../../docs/shared/ui.md) (the reasons).
