import SwiftUI

/// A loading bar that is a train: a track across its whole width, and a train of `cars`
/// cars that makes one trip from off the left edge to off the right edge, with the track
/// filling in behind it (`TrainRun`). While loading goes on it keeps going off the right
/// edge, slowing so its last car waits there; once `finishedAt` is set it speeds up and
/// leaves, and `onGone` is called when the last car is gone. With Reduce Motion it stands still and `onGone` is called as soon as
/// loading ends. Decorative: it says nothing to VoiceOver.
struct TrainLoader: View {
    var cars = 5
    var color: Color = .white
    /// When loading ended; `nil` while it goes on.
    var finishedAt: Date?
    var onGone: () -> Void = {}
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let train = LoadingLayout.trainSize(trackWidth: width, cars: cars)
            let stops = TrainRun.stops(width: width, trainWidth: train.width, cars: cars)
            let ended = finishedAt.map { $0.timeIntervalSince(start) }
            TimelineView(.animation(paused: reduceMotion)) { context in
                let trip = reduceMotion ? TrainRun.still
                    : TrainRun.progress(
                        context.date.timeIntervalSince(start),
                        finishedAt: ended,
                        stops: stops
                    )
                ZStack(alignment: .bottomLeading) {
                    Capsule().fill(color.opacity(0.28)).frame(height: 2)
                    Capsule().fill(color.opacity(0.9))
                        .frame(
                            width: TrainRun.filled(
                                trip: trip,
                                width: width,
                                trainWidth: train.width
                            ) * width,
                            height: 2
                        )
                    TrainShape(cars: cars)
                        .fill(color, style: FillStyle(eoFill: true))
                        .frame(width: train.width, height: train.height)
                        .offset(
                            x: TrainRun.trainX(trip: trip, width: width, trainWidth: train.width),
                            y: -2
                        )
                }
                .frame(width: width, height: proxy.size.height, alignment: .bottomLeading)
            }
            // When loading ends, wait for the train to leave, then say so.
            .task(id: ended) {
                guard let ended else { return }
                let gone = reduceMotion ? ended : TrainRun.endTime(finishedAt: ended, stops: stops)
                let wait = gone - Date().timeIntervalSince(start)
                if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
                guard !Task.isCancelled else { return }
                onGone()
            }
        }
        .frame(height: 24)
        .clipped()
        .accessibilityHidden(true)
    }
}

/// The train of `TrainFigure`, scaled to the frame: car bodies with their windows cut
/// out (fill it with `eoFill`), the lead car's rounded nose and windscreen, and wheels.
struct TrainShape: Shape {
    var cars: Int

    func path(in rect: CGRect) -> Path {
        let sx = rect.width / TrainFigure.width(cars: cars)
        let sy = rect.height / TrainFigure.height
        func r(
            _ x: CGFloat,
            _ y: CGFloat,
            _ w: CGFloat,
            _ h: CGFloat
        ) -> CGRect {
            CGRect(
                x: rect.minX + x * sx,
                y: rect.minY + y * sy,
                width: w * sx,
                height: h * sy
            )
        }
        var path = Path()
        let starts = TrainFigure.carStarts(cars: cars)
        for (index, x) in starts.enumerated() {
            let isLead = index == starts.count - 1
            if isLead {
                // The lead car: flat back, a long top, a nose curving down to the floor.
                path.move(to: CGPoint(x: rect.minX + x * sx, y: rect.minY + 1 * sy))
                path.addLine(to: CGPoint(x: rect.minX + (x + 15.5) * sx, y: rect.minY + 1 * sy))
                path.addCurve(
                    to: CGPoint(x: rect.minX + (x + 22) * sx, y: rect.minY + 7 * sy),
                    control1: CGPoint(x: rect.minX + (x + 19) * sx, y: rect.minY + 1 * sy),
                    control2: CGPoint(x: rect.minX + (x + 22) * sx, y: rect.minY + 3.5 * sy)
                )
                path.addLine(to: CGPoint(x: rect.minX + (x + 22) * sx, y: rect.minY + 8 * sy))
                path.addLine(to: CGPoint(x: rect.minX + x * sx, y: rect.minY + 8 * sy))
                path.closeSubpath()
                // The windscreen.
                path.move(to: CGPoint(x: rect.minX + (x + 17) * sx, y: rect.minY + 2.8 * sy))
                path.addCurve(
                    to: CGPoint(x: rect.minX + (x + 20.4) * sx, y: rect.minY + 5 * sy),
                    control1: CGPoint(x: rect.minX + (x + 18.6) * sx, y: rect.minY + 3.2 * sy),
                    control2: CGPoint(x: rect.minX + (x + 19.8) * sx, y: rect.minY + 4 * sy)
                )
                path.addLine(to: CGPoint(x: rect.minX + (x + 17) * sx, y: rect.minY + 5 * sy))
                path.closeSubpath()
            } else {
                path.addRect(
                    r(
                        x,
                        1,
                        TrainFigure.carLength,
                        7
                    )
                )
            }
            TrainFigure.windows(carStart: x).forEach { path.addRect(
                r(
                    $0.minX,
                    $0.minY,
                    $0.width,
                    $0.height
                )
            ) }
            TrainFigure.wheels(carStart: x, isLead: isLead).forEach {
                path.addEllipse(
                    in: r(
                        $0.x - 1,
                        $0.y - 1,
                        2,
                        2
                    )
                )
            }
        }
        return path
    }
}

#Preview {
    TrainLoader(finishedAt: nil)
        .padding(.vertical, 40)
        .background(Color(red: 0, green: 0.51, blue: 0.78))
}
