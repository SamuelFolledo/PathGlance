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
            .infoPopover(
                SettingsText.muteTips(kind).title,
                tips: SettingsText.muteTips(kind).tips,
                effect: nil
            )
            .accessibilityIdentifier("mute-\(kind.rawValue)")
        }
    }
}
