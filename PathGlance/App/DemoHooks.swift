#if DEBUG
import SwiftUI
import UIKit

/// What demo mode does to the screen once it is up (`DemoMode`, debug builds only): stands
/// the app upright, or on its side with `-forceLandscape YES`, since a simulator cannot be
/// turned from the command line (and stays as the last launch left it), and opens the
/// sheet `-demoOpen` names.
struct DemoHooks: ViewModifier {
    let model: AppModel

    func body(content: Content) -> some View {
        content
            .task {
                if let demo = model.demo { DemoHooks.turn(onSide: demo.forcesLandscape) }
                await model.openDemoSheet()
            }
    }

    /// Asks iOS to turn the window on its side or upright; the app allows both.
    static func turn(onSide: Bool) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let orientations: UIInterfaceOrientationMask = onSide ? .landscapeRight : .portrait
        for scene in scenes {
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: orientations)) { _ in }
        }
    }
}
#endif
