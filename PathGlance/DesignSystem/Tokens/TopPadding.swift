import CoreGraphics

// TODO: iOS-65 FolledoUI's theme has one top padding and expresses the paddings near the top of a screen as shares of it, so a
// client sets the base and the shares, never a number in a screen (the owner, 2026-12-13).

/// The screen's one top padding and the paddings worked out from it (the owner,
/// 2026-12-13: "I'd rather have the same to be consistent. Also make sure to let tokens or
/// whatever the client's these used for the top padding… We can also make the top padding
/// the same for the full screen view's content's top padding… constants if possible and
/// never hard coded numbers (we can also use decimals if needed so for example, maybe the
/// client wants content top padding to be the default 12 but wants the header view's
/// padding top padding to be 2/3 of the top padding set)").
///
/// Measured **from the top safe edge**, or from the screen's top where the screen keeps
/// nothing clear there (a phone on its side): the same in every orientation.
struct TopPadding: Equatable, Sendable {
    /// The top padding itself: over a full-screen page's first content that has no header.
    var base: CGFloat
    /// The share of `base` over a header's first row.
    var headerShare: CGFloat
    /// The share of `base` between a header (or a pinned bar) and the first content:
    /// the padding the header's fade is measured from (`HeaderFadeStyle`).
    var underHeaderShare: CGFloat

    /// Over a full-screen page's first content, where it has no header.
    var content: CGFloat { base }
    /// Over a header's first row: the title, its round buttons.
    var header: CGFloat { (base * headerShare).rounded() }
    /// Between a header and the first content.
    var underHeader: CGFloat { (base * underHeaderShare).rounded() }
}
