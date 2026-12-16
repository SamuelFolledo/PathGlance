import CoreGraphics

/// The arithmetic of `TagFlow`: tags in rows, a new row begun when the next tag does not
/// fit. Sizes in, rows and places out, so it can be checked without a view.
enum TagFlowMath {
    struct Row: Equatable {
        /// The tags in the row, by their place among the subviews.
        var items: [Int]
        var width: CGFloat
        var height: CGFloat
    }

    /// The rows `sizes` fall into in `width`. A tag with no size (nothing to draw) takes
    /// no place; one wider than the width has a row to itself.
    static func rows(sizes: [CGSize], width: CGFloat, spacing: CGFloat) -> [Row] {
        var rows: [Row] = []
        for (index, size) in sizes.enumerated() {
            if size.width == 0 && size.height == 0 { continue }
            if var last = rows.last, last.width + spacing + size.width <= width {
                last.items.append(index)
                last.width += spacing + size.width
                last.height = max(last.height, size.height)
                rows[rows.count - 1] = last
            } else {
                rows.append(Row(items: [index], width: size.width, height: size.height))
            }
        }
        return rows
    }

    /// The room the rows take: the width offered, or the widest row's when none was.
    static func size(rows: [Row], proposedWidth: CGFloat?, spacing: CGFloat) -> CGSize {
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: proposedWidth ?? rows.map(\.width).max() ?? 0, height: height)
    }

    /// Where each tag's top left corner goes.
    static func origins(
        rows: [Row],
        sizes: [CGSize],
        in bounds: CGRect,
        spacing: CGFloat
    ) -> [(index: Int, origin: CGPoint)] {
        var origins: [(index: Int, origin: CGPoint)] = []
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for index in row.items {
                origins.append((index, CGPoint(x: x, y: y)))
                x += sizes[index].width + spacing
            }
            y += row.height + spacing
        }
        return origins
    }
}
