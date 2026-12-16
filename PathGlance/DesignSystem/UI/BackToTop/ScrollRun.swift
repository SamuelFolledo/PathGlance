import CoreGraphics
import QuartzCore

/// A list carried from one place to another over a short time: where it stands at each
/// moment of the way. It starts fast and comes to rest gently, and takes longer the
/// further it goes, between the app's shortest and longest animation.
///
/// The list is put at each place in turn (`ScrollRunner`), a frame at a time. Asking the
/// scroll view itself to animate to a distance did not do it for a list that draws other
/// rows as it goes: it moved a little, stood still, and was put at the end over half a
/// second later (measured in the simulator, 2026-12-05).
struct ScrollRun: Equatable, Sendable {
    /// Where the scroll starts and ends, as distances down the content.
    var from: CGFloat
    var to: CGFloat
    /// Seconds it takes.
    var duration: Double

    /// A run takes the longest time from this many rooms away.
    static let farRooms: CGFloat = 2

    init(from: CGFloat, to: CGFloat, duration: Double) {
        self.from = from
        self.to = to
        self.duration = max(duration, 0)
    }

    /// A run in a scroll view with `room` points of height to show its content in.
    init(from: CGFloat, to: CGFloat, room: CGFloat) {
        self.init(
            from: from,
            to: to,
            duration: ScrollRun.duration(distance: abs(to - from), room: room)
        )
    }

    /// How long a run of `distance` takes: the shortest animation for a row or two,
    /// the longest from two rooms away on.
    static func duration(distance: CGFloat, room: CGFloat) -> Double {
        guard room > 0 else { return Theme.Motion.longest }
        let share = Double(min(max(distance / (room * farRooms), 0), 1))
        return Theme.Motion.shortest + (Theme.Motion.longest - Theme.Motion.shortest) * share
    }

    /// How much of the way is behind it `elapsed` seconds in, from 0 to 1: quick at
    /// first, slowing to rest.
    func progress(at elapsed: Double) -> CGFloat {
        guard duration > 0, elapsed < duration else { return 1 }
        let left = 1 - max(elapsed, 0) / duration
        return CGFloat(1 - left * left * left)
    }

    /// Where the list stands `elapsed` seconds in. At the end it is exactly `to`.
    func place(at elapsed: Double) -> CGFloat {
        isOver(at: elapsed) ? to : from + (to - from) * progress(at: elapsed)
    }

    func isOver(at elapsed: Double) -> Bool {
        elapsed >= duration
    }
}

/// Carries a list along a `ScrollRun`, a frame at a time: each frame it says where the
/// list is to be put, and the caller puts it there.
@MainActor
final class ScrollRunner: NSObject {
    private var link: CADisplayLink?
    private var run: ScrollRun?
    private var put: ((CGFloat) -> Void)?
    /// Seconds of the run behind it, and when the frame before this one was.
    private var elapsed: Double = 0
    private var last: CFTimeInterval?

    /// A frame that comes late counts for no more than this: drawing the rows a run
    /// starts with can hold the main thread a tenth of a second, and the run would
    /// otherwise be half over before its first frame.
    nonisolated static let longestFrame: Double = 1.0 / 30.0

    /// A run is under way.
    var isRunning: Bool { link != nil }

    /// Starts `run`, giving up any run under way. `put` is called once a frame with
    /// where the list is to stand, the last time with the run's end.
    func start(_ run: ScrollRun, put: @escaping (CGFloat) -> Void) {
        stop()
        self.run = run
        self.put = put
        let link = CADisplayLink(target: self, selector: #selector(step))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    /// Leaves the list where it is.
    func stop() {
        link?.invalidate()
        link = nil
        run = nil
        put = nil
        elapsed = 0
        last = nil
    }

    @objc private func step() {
        guard let run, let put else { return }
        let now = CACurrentMediaTime()
        elapsed += ScrollRunner.advance(since: last, now: now)
        last = now
        let place = run.place(at: elapsed)
        // Over first, so whoever is told the last place sees the run has ended.
        if run.isOver(at: elapsed) { stop() }
        put(place)
    }

    /// How much of a run a frame counts for: the time since the frame before, and
    /// never more than `longestFrame`. The first frame counts for nothing: the run
    /// starts with it.
    nonisolated static func advance(since last: CFTimeInterval?, now: CFTimeInterval) -> Double {
        guard let last else { return 0 }
        return min(max(now - last, 0), longestFrame)
    }
}
