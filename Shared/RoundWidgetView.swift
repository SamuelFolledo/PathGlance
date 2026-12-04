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
        // The warning sign, as small as it reads, at the top of the circle: outline for a
        // small issue or a short delay, filled for a big one. Nothing when all is well.
        .overlay(alignment: .top) {
            if let symbol = face?.sign.symbolName {
                Image(systemName: symbol)
                    .font(.system(size: 7, weight: .bold))
                    .padding(.top, 4)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(face?.spokenText ?? "No upcoming trains")
    }

    /// The large text's size: as big as its length allows, and bigger still when
    /// nothing sits above it.
    private func valueSize(_ face: RoundFace) -> CGFloat {
        // A unit beside the number takes about two digits' room, "m" about one.
        let count = face.value.count + (face.suffix.isEmpty ? 0 : (face.suffix.count > 1 ? 2 : 1))
        if face.top.isEmpty { return count > 5 ? 16 : (count > 3 ? 20 : (count > 2 ? 24 : (count > 1 ? 32 : 38))) }
        return count > 5 ? 14 : (count > 2 ? 18 : 26)
    }

    private func stacked(_ face: RoundFace) -> some View {
        VStack(spacing: -2) {
            if !face.top.isEmpty {
                Text(face.top)
                    .font(font(face.top.count > 5 ? 9 : 11, look.nameWeight))
                    .foregroundStyle(tint.top.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
                    // Where the view is animated (the app's preview), a row slides in
                    // and the rows beside it make room.
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            Text("\(Text(face.value).font(font(valueSize(face), face.isSuspended ? look.nameWeight : look.valueWeight)))\(Text(face.suffix.isEmpty ? "" : (face.suffix == "m" ? face.suffix : " \(face.suffix)")).font(font(10, look.boldTimes ? .semibold : .medium)))")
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
                    .font(font(isName ? 11 : 10, isName ? look.nameWeight : (look.boldTimes ? .semibold : .medium)))
                    .foregroundStyle(tint.bottom.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
                    .padding(.horizontal, 4)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 7)
    }

    /// Two lines take both of the circle's rows: the station is never drawn with them.
    private func twoLines(_ face: RoundFace) -> some View {
        VStack(spacing: 0) {
            ForEach(face.pairs, id: \.self) { pair in
                Text("\(Text(pair.label).font(font(13, look.nameWeight)))\(Text(" \(pair.value)").font(font(13, look.boldTimes ? .bold : .medium)))")
                    .foregroundStyle(tint.value.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
            }
        }
        .padding(.horizontal, 7)
    }
}
