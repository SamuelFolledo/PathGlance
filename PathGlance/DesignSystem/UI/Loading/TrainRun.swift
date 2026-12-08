import CoreGraphics
import Foundation

/// Where a loading train is, on its one trip across the screen.
///
/// The trip is measured from 0, the nose at the left edge (the whole train still off
/// screen), to 1, the tail past the right edge (the whole train gone). `hold` is the point
/// where the nose reaches the right edge, with the whole train on screen.
///
/// While the app is still loading, the train runs at `cruise` speed (a whole trip in 2.4
/// seconds) until `slowFrom` of the way to `hold`, then slows smoothly towards `hold`
/// without reaching it: it waits at the right edge for as long as loading takes. Once
/// loading has ended (`finishedAt`, seconds after the start), it speeds up from wherever
/// it is and leaves the screen at an average of twice cruise speed, and the screen goes
/// when it is gone. So a quick load is a quick trip, and a slow one is a train that
/// waits at the end. With Reduce Motion it stands still (`still`) and the screen goes as
/// soon as loading ends. (the owner, 2026-12-08)
enum TrainRun {
    /// Seconds for a whole trip at cruise speed.
    static let cruise: Double = 2.4
    /// The share of the way to `hold` after which a train still waiting slows down.
    static let slowFrom: Double = 0.8
    /// Leaving, the train averages this many times cruise speed.
    static let exitBoost: Double = 2
    /// The shortest time the last stretch takes, so a train never jumps off.
    static let shortestExit: Double = 0.3
    /// Where it stands with Reduce Motion: about halfway across.
    static let still: Double = 0.35

    static var speed: Double { 1 / cruise }

    /// Where the nose meets the right edge on a track `width` long with a train
    /// `trainWidth` long.
    static func hold(width: CGFloat, trainWidth: CGFloat) -> Double {
        let path = width + trainWidth
        return path > 0 ? Double(width / path) : 1
    }

    /// The trip after `t` seconds while loading goes on.
    static func waiting(_ t: Double, hold: Double) -> Double {
        let t = max(t, 0)
        let bend = hold * slowFrom
        let bendTime = bend / speed
        if t <= bendTime { return t * speed }
        let room = hold - bend
        return hold - room * exp(-speed * (t - bendTime) / room)
    }

    /// Its speed then, in trips a second.
    static func waitingSpeed(_ t: Double, hold: Double) -> Double {
        let bend = hold * slowFrom
        let bendTime = bend / speed
        if t <= bendTime { return speed }
        let room = hold - bend
        return speed * exp(-speed * (t - bendTime) / room)
    }

    /// How long the last stretch takes, from wherever loading ended.
    static func exitDuration(finishedAt: Double, hold: Double) -> Double {
        max(shortestExit, (1 - waiting(finishedAt, hold: hold)) / (speed * exitBoost))
    }

    /// Seconds after the start when the train is gone and the screen may go.
    static func endTime(finishedAt: Double, hold: Double) -> Double {
        max(finishedAt, 0) + exitDuration(finishedAt: max(finishedAt, 0), hold: hold)
    }

    /// The trip after `t` seconds, loading having ended `finishedAt` seconds after the
    /// start (`nil` while it goes on). Never past 1.
    static func progress(_ t: Double, finishedAt: Double?, hold: Double) -> Double {
        guard let end = finishedAt.map({ max($0, 0) }), t > end else { return waiting(t, hold: hold) }
        let from = waiting(end, hold: hold)
        let v = waitingSpeed(end, hold: hold)
        let d = exitDuration(finishedAt: end, hold: hold)
        let s = min(t - end, d)
        // Speeding up evenly from its speed then, to cover the rest in `d`.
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

    /// Where each car begins, from the back: the last one is the lead car.
    static func carStarts(cars: Int) -> [CGFloat] {
        (0..<max(cars, 1)).map { 1 + CGFloat($0) * (carLength + gap) }
    }

    /// A car's three windows, as rectangles in the same units.
    static func windows(carStart x: CGFloat) -> [CGRect] {
        [2, 7, 12].map { CGRect(x: x + $0, y: 2.6, width: 3, height: 2.4) }
    }

    /// A car's two wheels' centres; the lead car's front wheel sits under its nose.
    static func wheels(carStart x: CGFloat, isLead: Bool) -> [CGPoint] {
        [CGPoint(x: x + 4, y: 9), CGPoint(x: x + (isLead ? 17 : 15), y: 9)]
    }
}
