import Foundation

// TODO: iOS-65 FolledoUI's one blur for its containers: the header container (`HeaderContainerView`) and the footer container
// (`FooterContainerView`) both draw `BlurView`, the header's at the top edge and on by default, the footer's at the bottom edge,
// the same blur upside down, and off (clear) by default. The effect (Apple's or the custom fade), the strength (the custom
// fade's only) and Reduce Transparency are decided here once. Decided by the owner 2026-12-13: "let's create a BlurView that
// is used by this HeaderContainerView and FooterContainerView (where the blur view is reversed and default to off, while header
// is default to be on that shows the blur view)". UsualSpots has no such view: it uses the system's soft edge effect only.

/// The edge of the screen a blur is drawn against, fully on there and fading away from it.
enum BlurEdge: Equatable, Sendable {
    /// Under a header: fully on at the top of the screen.
    case top
    /// Behind a footer or a tab bar: the header's blur upside down, fully on at the bottom.
    case bottom

    /// The fade is drawn upside down: `HeaderFadeStyle` is laid out from the top.
    var isReversed: Bool { self == .bottom }
}

/// What one container's blur is: which edge, whether it is on, Apple's effect or the
/// custom fade, and how strongly the custom fade blurs. A container makes one with
/// `header(…)` or `footer(…)`, which hold each container's defaults; `BlurView` draws
/// what `drawing(…)` answers.
struct BlurSetting: Equatable, Sendable {
    var edge: BlurEdge
    /// Off is clear: nothing is drawn behind the container.
    var isOn: Bool
    /// Apple's soft scroll edge effect, or the custom fade.
    var effect: HeaderEffect
    /// The custom fade's strength (`HeaderBlur`, the Settings slider). Apple's has none.
    var strength: Double

    /// A header's blur is on unless a screen turns it off.
    static let headerIsOnByDefault = true
    /// A footer's is off (clear) unless a screen asks for it (the owner, 2026-12-11: "by
    /// default, especially for TabViews, the background should be clear").
    static let footerIsOnByDefault = false

    /// The blur under a header: at the top, on by default.
    static func header(
        effect: HeaderEffect,
        strength: Double,
        isOn: Bool = headerIsOnByDefault
    ) -> BlurSetting {
        BlurSetting(
            edge: .top,
            isOn: isOn,
            effect: effect,
            strength: HeaderBlur.clamped(strength)
        )
    }

    /// The blur behind a footer: at the bottom, off by default. It takes the header's
    /// strength (`headerStrength`) so top and bottom match, unless it keeps its own
    /// (`ownStrength`; the owner, 2026-12-12: "I want the default to be yes so they match").
    static func footer(
        effect: HeaderEffect,
        headerStrength: Double,
        isOn: Bool = footerIsOnByDefault,
        ownStrength: Double? = nil
    ) -> BlurSetting {
        BlurSetting(
            edge: .bottom,
            isOn: isOn,
            effect: effect,
            strength: HeaderBlur.clamped(ownStrength ?? headerStrength)
        )
    }

    /// What is drawn. Off: nothing. Reduce Transparency: the page's colour, solid, either
    /// effect. Apple's effect only where the container lies in a scroll view's bar
    /// (`inScrollBar`), since the system draws it only under a bar of controls it can see
    /// (docs/shared/folledoui-handoff.md, "Why HeaderFade exists"); elsewhere, a footer over
    /// a whole screen of tabs for one, the custom fade stands in for it.
    func drawing(reduceTransparency: Bool, inScrollBar: Bool) -> HeaderEffect.Drawing {
        guard isOn else { return HeaderEffect.Drawing() }
        let drawing = effect.drawing(reduceTransparency: reduceTransparency)
        if drawing.systemEdge, !inScrollBar { return HeaderEffect.Drawing(customFade: true) }
        return drawing
    }

    /// The fade's style for this blur: `base` with this blur's strength.
    func style(_ base: HeaderFadeStyle) -> HeaderFadeStyle {
        base.with(blur: strength)
    }
}
