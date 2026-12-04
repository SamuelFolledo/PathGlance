import Foundation

/// What the folded Train Format, Line Format and Layout sections say about how each
/// shape is set. An option that the rest of the look leaves without effect is not named.

extension WidgetStyle {
    var trainSummary: String {
        var parts = [maxTimes >= Board.mostPerLine ? "All that fit" : "Up to \(maxTimes)"]
        if skipNext { parts.append("skip next") }
        if isCompact { parts.append("compact") }
        return parts.joined(separator: ", ")
    }

    /// The lines drawn, not the number stored: a 3 waiting for the station to be hidden reads as 2.
    var lineSummary: String {
        if lineCount == 1 { return fillsRoom ? "1 line, filling the room" : "1 line" }
        return "\(lineCount) lines"
    }

    var layoutSummary: String { showsHeader ? "Station" : "No station" }
}

extension RoundLook {
    var trainSummary: String {
        var parts: [String] = [trainCount == 1 ? "1 train" : "Up to \(trainCount)"]
        if skipNext { parts.append("skip next") }
        return parts.joined(separator: ", ")
    }

    /// The lines drawn, not the number set.
    var lineSummary: String { lineCount == 2 ? "2 lines" : "1 line" }

    var layoutSummary: String {
        var parts: [String] = []
        parts.append(showsFrom ? "station" : "no station")
        parts.append(showsCircle ? "background" : "no background")
        let text = parts.joined(separator: ", ")
        return text.prefix(1).uppercased() + text.dropFirst()
    }
}

extension InlineLook {
    var trainSummary: String {
        var parts = [maxTrains == 1 ? "1 train" : "Up to \(maxTrains)"]
        if skipNext { parts.append("skip next") }
        if isCompact { parts.append("compact") }
        return parts.joined(separator: ", ")
    }

    var lineSummary: String { showsTwoLines ? "2 lines" : "1 line" }

    var layoutSummary: String {
        "\(showsFrom ? "Station" : "No station"), \(showsIssueMark ? "warning sign" : "no warning sign")"
    }
}
