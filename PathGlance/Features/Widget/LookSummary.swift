import Foundation

/// What a folded "Show" section says about how each shape is set. An option that the
/// rest of the look leaves without effect is not named.

extension WidgetStyle {
    var showSummary: String {
        var parts = [maxTimes >= Board.mostPerLine ? "All that fit" : "Up to \(maxTimes)"]
        if skipNext { parts.append("skip next") }
        if isCompact { parts.append("compact") }
        if !showsHeader { parts.append("no station") }
        if lineCount == 3 { parts.append("3 lines") }
        if onlyFirstLine { parts.append("1 line") }
        return parts.joined(separator: ", ")
    }
}

extension RoundLook {
    var showSummary: String {
        var parts: [String] = [trainCount == 1 ? "1 train" : "Up to \(trainCount)"]
        if skipNext { parts.append("skip next") }
        if canShowFrom, showsFrom { parts.append("station") }
        if !showsCircle { parts.append("no circle") }
        return parts.joined(separator: ", ")
    }
}

extension InlineLook {
    var showSummary: String {
        var parts = [maxTrains == 1 ? "1 train" : "Up to \(maxTrains)"]
        if skipNext { parts.append("skip next") }
        if isCompact { parts.append("compact") }
        if showsFrom { parts.append("station") }
        if bothLines { parts.append("2 lines") }
        if showsIssueMark { parts.append("issue mark") }
        return parts.joined(separator: ", ")
    }
}
