import CoreGraphics
import Foundation

/// Where a loading train is, on its one trip across the screen.
///
/// The trip is measured from 0, the nose at the left edge (the whole train still off
/// screen), to 1, the tail past the right edge (the whole train gone). Two points on it
/// (`Stops`): `bend`, where the nose reaches the right edge, and `hold`, where only the
/// last car is still on screen.
///
/// While the app is still loading, the train runs at `cruise` speed (a whole trip in 2.4
/// seconds) until its nose reaches the right edge, and keeps going off the edge, slowing
/// smoothly towards `hold` without reaching it: only a load that goes on keeps its last
/// car waiting at the edge. Once loading has ended (`finishedAt`, seconds after the
/// start), it speeds up from wherever it is and leaves the screen at an average of twice
/// cruise speed, and loading is over when the last car is gone. So a quick load is a
/// quick trip straight off the screen, and a slow one is a train whose last car waits at
/// the edge. With Reduce Motion it stands still (`still`) and the screen goes as soon as
/// loading ends. (the owner, 2026-12-08 and 2026-12-09)
enum TrainRun {
    /// Seconds for a whole trip at cruise speed.
    static let cruise: Double = 2.4
    /// Leaving, the train averages this many times cruise speed.
    static let exitBoost: Double = 2
    /// The shortest time the last stretch takes, so a train never jumps off.
    static let shortestExit: Double = 0.3
    /// Where it stands with Reduce Motion: about halfway across.
    static let still: Double = 0.35

    static var speed: Double { 1 / cruise }

    /// Where a train still waiting starts to slow (`bend`) and what it creeps towards
    /// (`hold`), as points of the trip.
    struct Stops: Equatable {
        let bend: Double
        let hold: Double
    }

    /// The stops on a track `width` long for a train `trainWidth` long of `cars` cars:
    /// slowing from where the nose meets the right edge, towards where only the last car
    /// (and the gap behind it) is left on screen.
    static func stops(width: CGFloat, trainWidth: CGFloat, cars: Int) -> Stops {
        let path = width + trainWidth
        guard path > 0 else { return Stops(bend: 1, hold: 1) }
        let tail = trainWidth * TrainFigure.lastCarShare(cars: cars)
        return Stops(bend: Double(width / path), hold: Double((path - tail) / path))
    }

    /// The trip after `t` seconds while loading goes on.
    static func waiting(_ t: Double, stops: Stops) -> Double {
        let t = max(t, 0)
        let bendTime = stops.bend / speed
        let room = stops.hold - stops.bend
        if t <= bendTime || room <= 0 { return min(t * speed, max(stops.hold, stops.bend)) }
        return stops.hold - room * exp(-speed * (t - bendTime) / room)
    }

    /// Its speed then, in trips a second.
    static func waitingSpeed(_ t: Double, stops: Stops) -> Double {
        let bendTime = stops.bend / speed
        let room = stops.hold - stops.bend
        if t <= bendTime { return speed }
        if room <= 0 { return 0 }
        return speed * exp(-speed * (t - bendTime) / room)
    }

    /// How long the last stretch takes, from wherever loading ended.
    static func exitDuration(finishedAt: Double, stops: Stops) -> Double {
        max(shortestExit, (1 - waiting(finishedAt, stops: stops)) / (speed * exitBoost))
    }

    /// Seconds after the start when the last car is gone and the screen may go.
    static func endTime(finishedAt: Double, stops: Stops) -> Double {
        max(finishedAt, 0) + exitDuration(finishedAt: max(finishedAt, 0), stops: stops)
    }

    /// The trip after `t` seconds, loading having ended `finishedAt` seconds after the
    /// start (`nil` while it goes on). Never past 1.
    static func progress(_ t: Double, finishedAt: Double?, stops: Stops) -> Double {
        guard let end = finishedAt.map({ max($0, 0) }), t > end else { return waiting(
            t,
            stops: stops
        ) }
        let from = waiting(end, stops: stops)
        let v = waitingSpeed(end, stops: stops)
        let d = exitDuration(finishedAt: end, stops: stops)
        let s = min(t - end, d)
        // Changing speed evenly from its speed then, to cover the rest in `d`.
        let a = 2 * (1 - from - v * d) / (d * d)
        return min(1, from + v * s + a * s * s / 2)
    }

    /// The left edge of a train `trainWidth` long at point `trip` of its trip across a
    /// track `width` long.
    static func trainX(trip: Double, width: CGFloat, trainWidth: CGFloat) -> CGFloat {
        CGFloat(trip) * (width + trainWidth) - trainWidth
    }

    /// The share of the track drawn behind the nose.
    static func filled(trip: Double, width: CGFloat, trainWidth: CGFloat) -> CGFloat {
        guard width > 0 else { return 0 }
        return min(1, max(0, CGFloat(trip) * (width + trainWidth) / width))
    }
}

/// The train drawn on a loading track, in the units of a box `height` 10 high: coaches
/// 20 long with a gap of 2, three windows and two wheels each, and a lead car with a
/// rounded nose and a windscreen. The same figure as the design page's five-car train.
enum TrainFigure {
    static let height: CGFloat = 10
    static let carLength: CGFloat = 20
    static let gap: CGFloat = 2

    /// The box a train of `cars` cars needs, nose included.
    static func width(cars: Int) -> CGFloat {
        CGFloat(max(cars, 1)) * (carLength + gap) + gap
    }

    /// The share of the train's length that its last car and the gap behind it take.
    static func lastCarShare(cars: Int) -> CGFloat {
        (gap + carLength) / width(cars: cars)
    }

    /// Where each car begins, from the back: the last one is the lead car.
    static func carStarts(cars: Int) -> [CGFloat] {
        (0..<max(cars, 1)).map { 1 + CGFloat($0) * (carLength + gap) }
    }

    /// A car's three windows, as rectangles in the same units.
    static func windows(carStart x: CGFloat) -> [CGRect] {
        [2, 7, 12].map { CGRect(
            x: x + $0,
            y: 2.6,
            width: 3,
            height: 2.4
        ) }
    }

    /// A car's two wheels' centres; the lead car's front wheel sits under its nose.
    static func wheels(carStart x: CGFloat, isLead: Bool) -> [CGPoint] {
        [CGPoint(x: x + 4, y: 9), CGPoint(x: x + (isLead ? 17 : 15), y: 9)]
    }
}
