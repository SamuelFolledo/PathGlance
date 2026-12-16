import SwiftUI
import UIKit

// TODO: iOS-65 FolledoUI reads the interface's turn once, at the app's root, and hands it down; nothing private is asked and no screen asks for it.
extension View {
    /// Reads which way up the interface stands from the window's scene and hands it
    /// down as `EnvironmentValues.screenTurn`, for the page's sides to be worked out
    /// from (`SensorHousing`, `PageSides`). Put it once, at the app's root.
    func readsScreenTurn() -> some View {
        modifier(ScreenTurnModifier())
    }
}

private struct ScreenTurnModifier: ViewModifier {
    @State private var turn = ScreenTurn.upright

    func body(content: Content) -> some View {
        content
            .environment(\.screenTurn, turn)
            .background {
                ScreenTurnReader { new in
                    if new != turn { turn = new }
                }
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
            }
    }
}

/// Draws nothing: watches its window's scene.
private struct ScreenTurnReader: UIViewRepresentable {
    let onChange: (ScreenTurn) -> Void

    func makeUIView(context: Context) -> TurnView {
        let view = TurnView()
        view.isUserInteractionEnabled = false
        view.onChange = onChange
        return view
    }

    func updateUIView(_ view: TurnView, context: Context) {
        view.onChange = onChange
    }

    final class TurnView: UIView {
        var onChange: (ScreenTurn) -> Void = { _ in }
        private var watch: NSKeyValueObservation?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            watch = nil
            guard let scene = window?.windowScene else { return }
            // The scene's geometry can be watched (it says so): a turn from one side
            // straight to the other changes no size and no inset, only this.
            watch = scene.observe(
                \.effectiveGeometry,
                options: [.initial, .new]
            ) { [weak self] _, _ in
                DispatchQueue.main.async { self?.report() }
            }
        }

        private func report() {
            guard let scene = window?.windowScene else { return }
            onChange(ScreenTurn(scene.effectiveGeometry.interfaceOrientation))
        }
    }
}

extension ScreenTurn {
    /// The system's name for the way the interface is turned, as the app's.
    init(_ orientation: UIInterfaceOrientation) {
        switch orientation {
        case .landscapeLeft: self = .landscapeLeft
        case .landscapeRight: self = .landscapeRight
        case .portraitUpsideDown: self = .upsideDown
        default: self = .upright
        }
    }
}
