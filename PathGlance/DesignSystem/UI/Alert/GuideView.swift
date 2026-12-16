import SwiftUI

/// A button as wide as the space it is given, for the bottom of a popup: one spans the
/// popup, two side by side in an `HStack` split it evenly.
struct WideButton: View {
    let title: String
    var symbol: String?
    var role: ButtonRole?
    var isProminent = false
    var identifier = ""
    let action: () -> Void

    var body: some View {
        if isProminent {
            // A destructive confirm is red, not the app's blue: it says what it will do.
            button.buttonStyle(.glassProminent).tint(role == .destructive ? .red : nil)
        } else {
            button.buttonStyle(.glass)
        }
    }

    private var button: some View {
        Button(role: role, action: action) {
            Group {
                if let symbol { Label(title, systemImage: symbol) } else { Text(title) }
            }
            .fontWeight(.semibold)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, minHeight: 30)
        }
        .accessibilityIdentifier(identifier)
    }
}

/// The body of the popup a `Guide` is shown in.
struct GuideView: View {
    let guide: Guide
    let close: () -> Void

    @State private var dontShowAgain = false
    @State private var chosen: Set<String> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(guide.points.enumerated()), id: \.offset) { index, point in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if guide.isNumbered {
                        Text("\(index + 1).")
                            .fontWeight(.semibold)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                    Text(point)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(.callout)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(guide.spoken(point, at: index))
            }
            ForEach(guide.options) { option in
                CheckRow(isOn: chosen.contains(option.id), shape: .square) {
                    chosen = Guide.toggled(option.id, in: chosen)
                } label: {
                    Text(option.title)
                }
                .accessibilityIdentifier("guideOption-\(option.id)")
            }
            if guide.canBeSilenced {
                CheckRow(isOn: dontShowAgain, shape: .square) {
                    dontShowAgain.toggle()
                } label: {
                    Text("Don't show this again")
                }
                .accessibilityIdentifier("guideDontShowAgain")
            }
            HStack(spacing: 12) {
                if let cancel = guide.cancel {
                    WideButton(title: cancel, identifier: "guideCancel") {
                        close()
                        guide.onCancel?()
                    }
                }
                WideButton(
                    title: guide.confirm,
                    role: guide.isDestructive ? .destructive : nil,
                    isProminent: true,
                    identifier: "guideConfirm"
                ) {
                    // It leaves the screen first: what it does may open the next guide.
                    close()
                    guide.confirmed(dontShowAgain: dontShowAgain, chosen: chosen)
                }
            }
            .padding(.top, Theme.Spacing.xs)
        }
    }
}
