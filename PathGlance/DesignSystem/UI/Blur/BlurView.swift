import SwiftUI

// TODO: iOS-69 BlurView moves to FolledoUI with the header and footer containers; nothing here names the app.

/// The one blur the header and footer containers draw (`HeaderContainerView`,
/// `FooterContainerView`): what `BlurSetting` says, against its edge. The custom fade
/// (`HeaderFade`) fills `extent`, upside down at the bottom edge; the solid colour of
/// Reduce Transparency fills `solidHeight`; Apple's effect is not a view but a scroll
/// view's own (`blurEdgeEffect`), so here it draws nothing. Takes no touches.
struct BlurView: View {
    let setting: BlurSetting
    /// The fade's size and ramp.
    let extent: HeaderFadeStyle.Extent
    /// How high the solid colour stands with Reduce Transparency on.
    let solidHeight: CGFloat
    var style: HeaderFadeStyle = .standard
    /// The page's colour: it tints the fade, and stands solid with Reduce Transparency.
    let color: Color
    /// The container lies in a scroll view's bar, where Apple's effect can be drawn.
    var inScrollBar = true
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let drawing = setting.drawing(
            reduceTransparency: reduceTransparency,
            inScrollBar: inScrollBar
        )
        Group {
            if drawing.solid {
                color.frame(height: solidHeight)
            } else if drawing.customFade, extent.height > 0 {
                HeaderFade(style: setting.style(style), extent: extent, color: color)
                    .scaleEffect(x: 1, y: setting.edge.isReversed ? -1 : 1)
                    .frame(height: extent.height)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension View {
    /// Apple's soft scroll edge effect at `setting`'s edge of this scroll view, shown only
    /// where `setting` draws it; the same modifiers either way, so a change of effect keeps
    /// the scroll view and where it stands.
    func blurEdgeEffect(_ setting: BlurSetting, inScrollBar: Bool = true) -> some View {
        modifier(BlurEdgeEffectModifier(setting: setting, inScrollBar: inScrollBar))
    }
}

private struct BlurEdgeEffectModifier: ViewModifier {
    let setting: BlurSetting
    let inScrollBar: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let edge: Edge.Set = setting.edge == .top ? .top : .bottom
        let shows = setting.drawing(
            reduceTransparency: reduceTransparency,
            inScrollBar: inScrollBar
        ).systemEdge
        content
            .scrollEdgeEffectStyle(.soft, for: edge)
            .scrollEdgeEffectHidden(!shows, for: edge)
    }
}
