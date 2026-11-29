import Foundation

/// What a folded "Show" section says about how each shape is set. An option that the
/// rest of the look leaves without effect is not named.

extension WidgetStyle {
    var showSummary: String {
        var parts = [maxTimes >= Board.mostPerLine ? "All that fit" : "Up to \(maxTimes)"]
        parts.append(showsMinutes ? "minutes" : "clock times")
        if showArrival, !showsMinutes { parts.append("arrival") }
        if skipNext { parts.append("skip next") }
        if showsPeriod, !showsMinutes { parts.append("AM/PM") }
        if timeFormat == .short, !showsMinutes { parts.append("compact") }
        if compress { parts.append("compressed") }
        if !showsHeader { parts.append("no station") }
        if lineCount == 3 { parts.append("3 lines") }
        return parts.joined(separator: ", ")
    }
}

extension RoundLook {
    var showSummary: String {
        var parts: [String] = [countsMinutes ? "Minutes" : "Clock times"]
        if skipNext { parts.append("Skip next") }
        if canShowFrom, showsFrom { parts.append("From") }
        if hasClock, showsPeriod { parts.append("AM/PM") }
        return parts.joined(separator: ", ")
    }
}

extension InlineLook {
    var showSummary: String {
        var parts = [maxTrains == 1 ? "1 train" : "Up to \(maxTrains)"]
        if showsFrom { parts.append("From") }
        parts.append(showsMinutes ? "minutes" : "clock times")
        if skipNext { parts.append("skip next") }
        if showsIssueMark { parts.append("issue mark") }
        return parts.joined(separator: ", ")
    }
}
