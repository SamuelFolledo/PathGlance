import SwiftUI

/// The whole round lock screen widget. The widget and the app's preview both draw this.
/// Line names are heavier than the numbers, as on the rectangle.
struct RoundWidgetView: View {
    let face: RoundFace?
    let look: RoundLook
    /// Only the app's preview colors anything.
    var tint = RoundTint()
    /// What to say when there is nothing to show.
    var emptyText = "No trains"

    private func font(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        look.font.font(size: look.fontSize(size), weight: weight)
    }

    var body: some View {
        Group {
            if let face {
                // Rows of a line's name beside its train, or one line stacked in the circle.
                if face.pairs.isEmpty { stacked(face) } else { twoLines(face) }
            } else {
                Text(emptyText)
                    .font(font(11))
                    .multilineTextAlignment(.center)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // The warning sign, as small as it reads: outline for a small issue or a short
        // delay, filled for a big one, nothing when all is well. Alone at the top of the
        // circle only when no top row stands there; otherwise it leads that row (`stacked`).
        .overlay(alignment: .top) {
            if let face, face.signPlace == .above, let symbol = face.sign.symbolName {
                Image(systemName: symbol)
                    .font(.system(size: 7, weight: .bold))
                    .padding(.top, 4)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(face?.spokenText ?? "No upcoming trains")
    }

    private func stacked(_ face: RoundFace) -> some View {
        VStack(spacing: -2) {
            if !face.top.isEmpty {
                // A sign leads the row it would otherwise lie over.
                Text("\(signLead(face).font(.system(size: 7, weight: .bold)))\(Text(face.top))")
                    .font(font(face.top.count > 5 ? 9 : 11, look.nameWeight))
                    .foregroundStyle(tint.top.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
                    // Where the view is animated (the app's preview), a row slides in
                    // and the rows beside it make room.
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            Text(
                "\(Text(face.value).font(font(face.valueSize, face.isSuspended ? look.nameWeight : look.valueWeight)))\(Text(face.suffix.isEmpty ? "" : (face.suffix == "m" ? face.suffix : " \(face.suffix)")).font(font(10, look.boldTimes ? .semibold : .medium)))"
            )
            .contentTransition(.numericText())
            .foregroundStyle(tint.value.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
            // The circle is narrower at the top and bottom than its frame: the large
            // text shrinks to the width it really has instead of running over the edge.
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .padding(.horizontal, face.top.isEmpty || face.bottom.isEmpty ? 3 : 0)
            if !face.bottom.isEmpty {
                // The line's name is heavy wherever it sits; units and times are not.
                let isName = face.bottom == face.label
                Text(face.bottom)
                    .font(
                        font(
                            isName ? 11 : 10,
                            isName ? look.nameWeight : (look.boldTimes ? .semibold : .medium)
                        )
                    )
                    .foregroundStyle(tint.bottom.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
                    .padding(.horizontal, 4)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 7)
        .padding(.top, face.signClearance)
    }

    /// The sign in front of the top row's text, with a thin space after it; nothing
    /// when the sign stands elsewhere or there is none.
    private func signLead(_ face: RoundFace) -> Text {
        guard face.signPlace == .inTopRow, let symbol = face.sign.symbolName else { return Text(
            verbatim: ""
        ) }
        return Text("\(Image(systemName: symbol))\u{2009}")
    }

    /// Two lines take both of the circle's rows: the station is never drawn with them.
    private func twoLines(_ face: RoundFace) -> some View {
        VStack(spacing: 0) {
            ForEach(face.pairs, id: \.self) { pair in
                Text(
                    "\(Text(pair.label).font(font(13, look.nameWeight)))\(Text(" \(pair.value)").font(font(13, look.boldTimes ? .bold : .medium)))"
                )
                .foregroundStyle(tint.value.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
            }
        }
        .padding(.horizontal, 7)
    }
}
