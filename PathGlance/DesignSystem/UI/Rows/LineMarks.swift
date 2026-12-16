import SwiftUI

// TODO: iOS-69 LabelDivider, SplitRail, SplitRing and RailColumn name nothing of the app (they take colours and words) and can move to FolledoUI as they are; UsualSpots has only the plain hairline (DividerBaseView), no divider with words in it (looked 2026-12-11).

extension Color {
    /// A colour from its red, green and blue, two hexadecimal digits each: `0xEF3941`.
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// A few words between two lines, across the width it is given: where something in a
/// list changes. Each line has its own colour, so a divider can say two things at once.
struct LabelDivider: View {
    let text: String
    var font: Font = .footnote.weight(.semibold)
    /// The words' colour.
    var textStyle: AnyShapeStyle = AnyShapeStyle(.secondary)
    /// The line before the words and the line after them.
    var leading: Color = Color(.separator)
    var trailing: Color = Color(.separator)
    /// How thick the lines are.
    var lineWidth: CGFloat = 1

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            line(leading)
            Text(text)
                .font(font)
                .foregroundStyle(textStyle)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .layoutPriority(1)
            line(trailing)
        }
    }

    private func line(_ color: Color) -> some View {
        Capsule()
            .fill(color)
            .frame(minWidth: Theme.Spacing.lg)
            .frame(height: lineWidth)
    }
}

/// An upright rail in one colour, or in several side by side, split lengthwise: a line
/// that is two lines' trains in one is drawn half and half.
struct SplitRail: View {
    let colors: [Color]
    /// The whole rail's width, shared equally between the colours.
    var width: CGFloat = 3

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(colors.enumerated()), id: \.offset) { _, color in
                Rectangle().fill(color)
            }
        }
        .frame(width: width)
    }
}

/// An upright rail down a column of equal rows, with a mark in the middle of each, as
/// one drawing. In each row the rail runs from the top down to the middle in one set of
/// colours and from the middle down in another, either of which may be left out, so a
/// rail can start or stop at a mark and change colour there; each stretch is split
/// lengthwise like `SplitRail`. A long list draws one of these for a block of rows, not
/// a stack of shapes per row (2026-12-14: six shape views a row made the Timeline look
/// of the train list the one that lagged when scrolled).
struct RailColumn: View {
    /// What stands in the middle of a row.
    enum Mark: Equatable {
        /// A ring, in one colour or with its left half in the first colour and its right
        /// half in the last, filled with the cutout colour.
        case ring([Color], diameter: CGFloat, lineWidth: CGFloat)
        /// A filled dot with a border of the cutout colour around it.
        case dot(Color, diameter: CGFloat, border: CGFloat)
    }

    /// One row's stretch of rail.
    struct Stop: Equatable {
        /// The colours from the row's top to its middle; `nil` draws no rail there.
        var above: [Color]?
        /// The colours from the row's middle to its bottom; `nil` draws no rail there.
        var below: [Color]?
        var mark: Mark?
        /// The row is greyed, and its stretch of rail with it.
        var opacity: Double = 1
    }

    let stops: [Stop]
    let rowHeight: CGFloat
    /// The colour behind the rail, which a mark's border and a ring's inside are cut in.
    var cutout: Color = .clear
    /// The width of a rail in one colour; a split rail is `splitWidth` wide.
    var width: CGFloat = 3
    var splitWidth: CGFloat = 4

    var body: some View {
        Canvas { context, size in
            let x = size.width / 2
            for (index, stop) in stops.enumerated() {
                var row = context
                row.opacity = stop.opacity
                let top = CGFloat(index) * rowHeight, middle = top + rowHeight / 2
                if let above = stop.above { band(
                    above,
                    from: top,
                    to: middle,
                    x: x,
                    in: row
                ) }
                if let below = stop.below { band(
                    below,
                    from: middle,
                    to: top + rowHeight,
                    x: x,
                    in: row
                ) }
                if let mark = stop.mark { draw(
                    mark,
                    at: CGPoint(x: x, y: middle),
                    width: size.width,
                    in: row
                ) }
            }
        }
        .accessibilityHidden(true)
    }

    private func draw(
        _ mark: Mark,
        at center: CGPoint,
        width: CGFloat,
        in context: GraphicsContext
    ) {
        switch mark {
        case .ring(let colors, let diameter, let lineWidth):
            context.fill(circle(center, diameter / 2), with: .color(cutout))
            let ring = circle(center, diameter / 2 - lineWidth / 2)
            guard colors.count > 1, let first = colors.first, let last = colors.last else {
                context.stroke(ring, with: .color(colors.first ?? .gray), lineWidth: lineWidth)
                return
            }
            for (color, side) in [(first, CGRect(
                x: 0,
                y: center.y - diameter,
                width: center.x,
                height: diameter * 2
            )),
                                  (last, CGRect(
                                      x: center.x,
                                      y: center.y - diameter,
                                      width: width - center.x,
                                      height: diameter * 2
                                  ))] {
                var half = context
                half.clip(to: Path(side))
                half.stroke(ring, with: .color(color), lineWidth: lineWidth)
            }
        case .dot(let color, let diameter, let border):
            context.fill(circle(center, diameter / 2), with: .color(cutout))
            context.fill(circle(center, diameter / 2 - border), with: .color(color))
        }
    }

    private func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
        Path(
            ellipseIn: CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            )
        )
    }

    private func band(
        _ colors: [Color],
        from top: CGFloat,
        to bottom: CGFloat,
        x: CGFloat,
        in context: GraphicsContext
    ) {
        guard !colors.isEmpty, bottom > top else { return }
        let total = colors.count > 1 ? splitWidth : width
        let each = total / CGFloat(colors.count)
        for (index, color) in colors.enumerated() {
            context.fill(
                Path(
                    CGRect(
                        x: x - total / 2 + each * CGFloat(index),
                        y: top,
                        width: each,
                        height: bottom - top
                    )
                ),
                with: .color(color)
            )
        }
    }
}

/// A ring in one colour, or in two, half and half: the left half in the first colour and
/// the right half in the second. `fill` is what shows inside it.
struct SplitRing: View {
    let colors: [Color]
    var lineWidth: CGFloat = 2.5
    var fill: Color = .clear

    var body: some View {
        ZStack {
            Circle().fill(fill)
            if colors.count > 1, let first = colors.first, let last = colors.last {
                // A circle's outline starts at three o'clock and runs clockwise: the
                // quarter turn puts the two halves left and right.
                Circle().inset(by: lineWidth / 2).trim(from: 0, to: 0.5).stroke(first, lineWidth: lineWidth).rotationEffect(.degrees(90))
                Circle().inset(by: lineWidth / 2).trim(from: 0.5, to: 1).stroke(last, lineWidth: lineWidth).rotationEffect(.degrees(90))
            } else {
                Circle().strokeBorder(colors.first ?? Color(.systemGray3), lineWidth: lineWidth)
            }
        }
    }
}
