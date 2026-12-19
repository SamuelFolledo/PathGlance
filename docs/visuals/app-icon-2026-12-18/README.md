# The app icon's three appearances (2026-12-18)

[`variants.png`](variants.png): the three 1024-point images in `PathGlance/Assets.xcassets/AppIcon.appiconset`, side by side at 400 points with iOS's rounded corners, for the [App icon](../../shared/tokens.md#app-icon) section, which owns them.

- **Light (any)**: `AppIcon-1024.png`, design G5, unchanged since 2026-11-26.
- **Dark**: `AppIcon-1024-dark.png`, drawn over a near-black gradient standing in for the ground iOS gives a dark icon.
- **Tinted**: `AppIcon-1024-tinted.png`, multiplied by a blue standing in for a rider's tint over the same ground. iOS's own tinting may differ in how light the greys come out.

Made by a script outside the repo (a redraw of G5's shapes in Core Graphics, measured from `AppIcon-1024.png`). Not seen on a phone's Home Screen.
