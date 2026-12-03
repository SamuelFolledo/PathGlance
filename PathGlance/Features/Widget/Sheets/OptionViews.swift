import SwiftUI

/// A check row per kind of issue. A checked kind is muted: still listed in the Issues tab,
/// but not counted on its badge and not shown on the widget.
struct MutedKindRows: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ForEach(IssueKind.allCases, id: \.self) { kind in
            CheckRow(isOn: model.mutedKinds.contains(kind)) {
                // The same question the issue sheet asks: muting hides things.
                model.toggleMute(kind)
            } label: {
                Label(kind.pluralTitle, systemImage: kind.symbolName)
            }
            .infoPopover("Mute \(kind.pluralTitle.lowercased())",
                         "Checked: these stay in the Issues tab but leave its badge, the banners on Trains and the lock screen widgets.",
                         kind == .delay ? "Muting delays also hides the warning signs for late trains." : "Elevator notices start out muted.")
            .accessibilityIdentifier("mute-\(kind.rawValue)")
        }
    }
}
