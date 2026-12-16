import Foundation

/// PATH's four lines, with the colour PATH's own map gives each (the owner's figures,
/// 2026-12-05). The colours are for drawing a line: a rail, a ring, the two lines of a
/// divider. The app's accent, the blue of selection and buttons, is not one of them.
enum PathLine: String, CaseIterable, Identifiable, Sendable {
    case newarkWorldTrade = "NWK-WTC"
    case hobokenWorldTrade = "HOB-WTC"
    case journalSquare33 = "JSQ-33"
    case hoboken33 = "HOB-33"

    var id: String { rawValue }

    /// The code PATH uses for the line in its alerts: "JSQ-33".
    var code: String { rawValue }

    /// "Newark – World Trade Center"
    var name: String {
        switch self {
        case .newarkWorldTrade: return "Newark – World Trade Center"
        case .hobokenWorldTrade: return "Hoboken – World Trade Center"
        case .journalSquare33: return "Journal Square – 33rd Street"
        case .hoboken33: return "Hoboken – 33rd Street"
        }
    }

    /// The line's colour as red, green and blue, two hexadecimal digits each.
    var hex: UInt32 {
        switch self {
        case .newarkWorldTrade: return 0xEF3941
        case .hobokenWorldTrade: return 0x009E58
        case .journalSquare33: return 0xFDB827
        case .hoboken33: return 0x0082C6
        }
    }

    /// The stops trains of the line call at, in order. Journal Square – 33rd Street is
    /// listed with Hoboken, where only its night and weekend trains call.
    var stations: [Station] { PathLines.stations[rawValue] ?? [] }

    /// The line's two ends.
    var ends: [Station] { [stations.first, stations.last].compactMap { $0 } }
}

/// What a train is running as: one of the four lines, or the combined service of nights,
/// weekends and holidays, Journal Square – 33rd Street by way of Hoboken, which is two
/// lines' trains in one.
enum PathService: Equatable, Sendable {
    case line(PathLine)
    case journalSquare33ViaHoboken

    /// The colours of the service: one line for a plain one, two for the combined
    /// service, Journal Square – 33rd Street's and Hoboken – 33rd Street's. The line
    /// being looked at comes first: seen from the Hoboken side (`viewed` is Hoboken –
    /// 33rd Street) the order is the other way round.
    func lines(viewed: PathLine? = nil) -> [PathLine] {
        switch self {
        case .line(let line): return [line]
        case .journalSquare33ViaHoboken:
            return viewed == .hoboken33 ? [.hoboken33, .journalSquare33] : [.journalSquare33, .hoboken33]
        }
    }

    /// The service the stored schedule recorded for a train.
    init(_ line: ScheduleLine) {
        switch line {
        case .newarkWorldTrade: self = .line(.newarkWorldTrade)
        case .journalSquare33: self = .line(.journalSquare33)
        case .journalSquare33ViaHoboken: self = .journalSquare33ViaHoboken
        case .hoboken33: self = .line(.hoboken33)
        case .hobokenWorldTrade: self = .line(.hobokenWorldTrade)
        }
    }

    /// The service of a train boarded at `origin` that ends its run at `terminal`, for
    /// a train whose line the stored schedule does not have (one stored before
    /// 2026-12-12, or a table the importer did not know).
    /// `viaHoboken` says the schedule shows it calling at Hoboken on the way and
    /// carrying on (`ScheduleData.runsViaHoboken`).
    ///
    /// The schedule the app keeps has each train's later stops and no line: the line is
    /// read from where the train is boarded and where it ends.
    /// - A train that calls at Hoboken and carries on is the combined service; so is one
    ///   from Hoboken to a stop only Journal Square's trains reach (Grove Street,
    ///   Journal Square).
    /// - Otherwise it is the line that has both stops, the one that ends at `terminal`
    ///   where two do (at Grove Street a train ending at Journal Square is Journal
    ///   Square – 33rd Street's, one ending at Newark is Newark – World Trade Center's).
    /// - Where two lines share both the stop and the end, the schedule cannot tell them
    ///   apart, and the first in this order is taken: Newark – World Trade Center over
    ///   Hoboken – World Trade Center (Exchange Place to World Trade Center), Journal
    ///   Square – 33rd Street over Hoboken – 33rd Street (Christopher Street to 33rd
    ///   Street). From Hoboken itself a train to 33rd Street reads as Hoboken – 33rd
    ///   Street at all hours, though at night it is the combined service's.
    static func of(origin: Station, terminal: Station, viaHoboken: Bool) -> PathService? {
        guard origin != terminal else { return nil }
        if viaHoboken { return .journalSquare33ViaHoboken }
        // Journal Square – 33rd Street's own trains do not call at Hoboken.
        func stops(_ line: PathLine) -> [Station] {
            line == .journalSquare33 ? line.stations.filter { $0 != .hoboken } : line.stations
        }
        let order: [PathLine] = [.newarkWorldTrade, .journalSquare33, .hobokenWorldTrade, .hoboken33]
        let serving = order.filter { stops($0).contains(origin) && stops($0).contains(terminal) }
        if let ending = serving.first(
            where: { $0.ends.contains(terminal) }
        ) ?? serving.first { return .line(ending) }
        let combined = PathLine.journalSquare33.stations
        return combined.contains(origin) && combined.contains(
            terminal
        ) ? .journalSquare33ViaHoboken : nil
    }

    /// The colours to draw a train's line in on the Trains tab, for the list from
    /// `origin` to `target`: the service's lines, with Hoboken – 33rd Street's first
    /// when the rider is at Hoboken or looking at trains to it, and Journal Square –
    /// 33rd Street's first otherwise. Empty when the service is not known.
    ///
    /// `line` is the train's line as the schedule recorded it at import, and it is the
    /// answer when there is one; without it the service is read from the stops
    /// (`of(origin:terminal:viaHoboken:)`).
    static func lines(
        origin: Station,
        target: Station,
        terminal: Station?,
        viaHoboken: Bool,
        line: ScheduleLine? = nil
    ) -> [PathLine] {
        let read = terminal.flatMap { of(origin: origin, terminal: $0, viaHoboken: viaHoboken) }
        guard let service = line.map(PathService.init) ?? read else { return [] }
        return service.lines(
            viewed: origin == .hoboken || target == .hoboken ? .hoboken33 : .journalSquare33
        )
    }
}
