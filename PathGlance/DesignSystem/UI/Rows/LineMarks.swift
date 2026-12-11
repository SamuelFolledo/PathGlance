import SwiftUI

// TODO: iOS-69 LabelDivider, SplitRail and SplitRing name nothing of the app (they take colours and words) and can move to FolledoUI as they are; UsualSpots has only the plain hairline (DividerBaseView), no divider with words in it (looked 2026-12-11).

extension Color {
    /// A colour from its red, green and blue, two hexadecimal digits each: `0xEF3941`.
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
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
