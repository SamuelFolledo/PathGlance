import Foundation

// TODO: iOS-69 HeaderEffect moves to FolledoUI with HeaderFade: nothing here names the app.
// TODO: iOS-65 A FolledoUI rule of the header container: one switch between the system's soft scroll edge effect (the
// package's default) and the custom HeaderFade (the fallback, for where the system's fails: docs/shared/folledoui-handoff.md,
// "Why HeaderFade exists"). Set once in a theme at the app's root, or on one container (`glassHeader(effect:)`).
/// What softens the content that scrolls under a glass header: **Apple's soft scroll edge
/// effect** (`.system`, `scrollEdgeEffectStyle(.soft, for: .top)` under a `safeAreaBar`, as
/// UsualSpots draws it) or **our own fade** (`.custom`, `HeaderFade`, which takes a strength,
/// the Header blur setting).
///
/// The owner, 2026-12-13: "let's default FolledoUI to use Apple's solution then my custom
/// solution if needed". The package's default is `.system` with `.custom` as the fallback.
/// **PathGlance's default stays `.custom`** (`Theme.Header.effect`; the owner, 2026-12-14,
/// prefers our `HeaderFade` over Apple's built-in for PathGlance), and **the switch stays
/// in Settings for everyone** ("Header": "Apple's" or "Custom", applied at once; decided
/// 2026-12-14). How soft the custom fade is, is the theme's (`Theme.Header.softness`).
///
/// Use: set it once at the app's root (`.environment(\.headerEffect, …)`), or on one
/// container (`glassHeader(effect:)`) where Apple's effect fails. Not: per screen to taste.
enum HeaderEffect: String, CaseIterable, Identifiable, Sendable {
    /// Apple's soft scroll edge effect.
    case system
    /// The custom fade, `HeaderFade`.
    case custom

    var id: String { rawValue }

    /// FolledoUI's default.
    static let packageDefault = HeaderEffect.system
    /// What a screen uses where the system's effect fails it.
    static let fallback = HeaderEffect.custom

    /// A stored word read back: the effect it names, or `standard` for nothing stored or
    /// a word that names none.
    static func stored(_ word: String?, standard: HeaderEffect) -> HeaderEffect {
        word.flatMap(HeaderEffect.init(rawValue:)) ?? standard
    }

    /// Whether the header's blur strength (`HeaderBlur`) changes anything: only the custom
    /// fade takes one. The system's effect cannot be tuned.
    var takesBlur: Bool { self == .custom }

    /// What a page under a glass header draws behind the header and its pinned bar.
    struct Drawing: Equatable, Sendable {
        /// The system's soft scroll edge effect, under a `safeAreaBar`.
        var systemEdge = false
        /// The custom fade, `HeaderFade`.
        var customFade = false
        /// The page's colour, solid: nothing shows through.
        var solid = false
    }

    /// With Reduce Transparency on, either effect gives way to the page's colour, solid,
    /// and the system's effect is hidden; otherwise each draws its own and only its own,
    /// so the two never stack.
    func drawing(reduceTransparency: Bool) -> Drawing {
        if reduceTransparency { return Drawing(solid: true) }
        return self == .system ? Drawing(systemEdge: true) : Drawing(customFade: true)
    }
}
