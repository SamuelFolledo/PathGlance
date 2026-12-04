import Combine
import SwiftUI
import UIKit

// A row that sets a small whole number two ways, as the system's Print sheet sets its
// copies: a stepper, and beside it a field to type the number into.
//
//     CountRow(id: "copies", title: "Copies", note: "Up to 9", count: $copies, most: 9)
//
// Typing happens with a numbers-only keypad and a Cancel and Save bar over it. The bar and
// the layer that catches a touch anywhere else belong to the screen, not the row: the
// screen's root owns a `CountEditSession`, puts it in the environment, shows
// `CountEditBar` at its bottom edge while `isEditing`, and lays `CountEditCatcher` over
// its content (see `ContentView`).
//
// The rules of what can be typed and what a number becomes are `CountEntry`, which is
// plain values and is unit-tested.

/// A count with its name and a note at the left and, at the right, a field holding what it
/// is set to and then the system's stepper, the way the Print sheet sets copies. Nothing
/// in it is tinted. Room is held for the widest thing the field can read, so neither the
/// row's height nor the stepper's place changes with the value.
struct CountRow: View {
    /// Names the row for tests; the field is "`id`-field".
    let id: String
    let title: String
    let note: String
    @Binding var count: Int
    let entry: CountEntry
    var isEnabled = true
    /// Called when typing starts and when it ends, so the screen can bring the row into view.
    var onEditing: (Bool) -> Void = { _ in }

    @EnvironmentObject private var session: CountEditSession
    @State private var isTyping = false
    @State private var text = ""
    /// The count when typing began: what Cancel goes back to.
    @State private var before = 1

    init(id: String, title: String, note: String, count: Binding<Int>, most: Int, topMeans: String? = nil, isEnabled: Bool = true,
         onEditing: @escaping (Bool) -> Void = { _ in }) {
        self.id = id
        self.title = title
        self.note = note
        _count = count
        entry = CountEntry(most: most, topMeans: topMeans)
        self.isEnabled = isEnabled
        self.onEditing = onEditing
    }

    private var value: Int { entry.clamped(count) }
    /// At rest the top value may read as words, drawn over a field that holds the digit.
    private var showsWords: Bool { !isTyping && entry.readsAsWords(value) }

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            field
            Stepper(title, value: Binding { value } set: { count = entry.clamped($0) }, in: 1...entry.most)
                .labelsHidden()
                .disabled(!isEnabled)
        }
        .padding(.vertical, 6)
        .overlay(alignment: .bottom) { Divider() }
        .accessibilityElement(children: .contain)
        .accessibilityValue(entry.resting(value))
        .accessibilityIdentifier(id)
        .onChange(of: count) { _, new in
            // The stepper moved while the field was open: the two stay in step.
            if isTyping, let inStep = entry.inStep(text: text, count: new) { text = inStep }
        }
        .onChange(of: isTyping) { _, typing in onEditing(typing) }
    }

    /// The field took the keyboard. Its text is set in the same breath, so the field
    /// never stands empty and the whole number is there to be selected.
    private func begin() {
        guard !isTyping else { return }
        before = value
        text = entry.editing(value)
        isTyping = true
        session.begin(id, save: save, cancel: cancel)
    }

    /// The field gave the keyboard up. If nobody said Save or Cancel (the system put the
    /// keyboard away, another tab came forward), nothing is kept.
    private func end() {
        if session.owner == id { session.cancel() }
        isTyping = false
    }

    /// The value, in a faint box that says it can be typed into.
    private var field: some View {
        ZStack {
            // Never seen: the widest and tallest things the field can read hold its room.
            ForEach(entry.widest, id: \.self) { other in
                Text(other)
                    .hidden()
                    .accessibilityHidden(true)
            }
            if showsWords {
                Text(CountEntry.stacked(entry.resting(value)))
                    .foregroundStyle(isEnabled ? .primary : .secondary)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .monospacedDigit()
        .multilineTextAlignment(.center)
        .fixedSize()
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, Theme.Spacing.xs)
        .frame(minWidth: CountRow.boxWidth, minHeight: CountRow.fieldHeight)
        .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 8))
        .overlay {
            DigitField(text: isTyping ? text : entry.editing(value), isFocused: isTyping, showsText: !showsWords, isEnabled: isEnabled,
                       label: title, spoken: isTyping ? nil : entry.resting(value), identifier: "\(id)-field", onBegin: begin, onEnd: end) { proposed in
                let typed = entry.typed(proposed)
                text = typed.text
                // The widget's preview follows as the number is typed; Cancel puts it back.
                if let value = typed.value { count = value }
                if typed.corrected { CountRow.saysItChanged() }
                return typed.text
            }
            // The box is narrow, so the row's name keeps its line; the field that takes
            // the touch is wider than the box, into the gaps at its sides.
            .padding(.horizontal, -CountRow.reach)
        }
    }

    /// The box round a single digit is this wide and as high as the stepper; the field
    /// takes touches `reach` further out at each side, a finger's width in all.
    static let boxWidth: CGFloat = 28
    static let fieldHeight: CGFloat = 32
    static let reach: CGFloat = 8
    static let fieldSide: CGFloat = boxWidth + 2 * reach

    /// Save: the typed number, held to what the row allows.
    private func save() {
        let saved = entry.saved(text, before: before)
        count = saved.value
        text = entry.editing(saved.value)
        if saved.corrected { CountRow.saysItChanged() }
        isTyping = false
    }

    /// Cancel: the count from before the field was opened.
    private func cancel() {
        count = before
        isTyping = false
    }

    /// The tap that says "that is not the number you typed".
    private static func saysItChanged() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

/// A text field that only ever holds what `change` makes of a change: the row's digits.
/// It is UIKit's, because its delegate sees a change before it happens, whether it was
/// typed, pasted, dictated or came from a hardware keyboard; a SwiftUI field can only put
/// right what is already in it.
private struct DigitField: UIViewRepresentable {
    let text: String
    /// Whether the row wants it to hold the keyboard. Taking it by a tap is reported
    /// with `onBegin`, losing it with `onEnd`.
    let isFocused: Bool
    /// Off while the row draws words over the field.
    let showsText: Bool
    let isEnabled: Bool
    let label: String
    /// What VoiceOver reads as its value at rest; while typing, the text itself.
    let spoken: String?
    let identifier: String
    let onBegin: () -> Void
    let onEnd: () -> Void
    /// Handed the whole text as it would be after a change; returns what it becomes.
    let change: (String) -> String

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.delegate = context.coordinator
        field.keyboardType = .numberPad
        field.textAlignment = .center
        field.adjustsFontForContentSizeCategory = true
        field.font = DigitField.font
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.smartInsertDeleteType = .no
        field.inputAssistantItem.leadingBarButtonGroups = []
        field.inputAssistantItem.trailingBarButtonGroups = []
        field.addTarget(context.coordinator, action: #selector(Coordinator.edited(_:)), for: .editingChanged)
        // The row gives it its size; it never asks for more.
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {
        context.coordinator.parent = self
        if field.text != text { field.text = text }
        field.textColor = showsText ? (isEnabled ? .label : .secondaryLabel) : .clear
        field.tintColor = showsText ? nil : .clear
        field.isEnabled = isEnabled
        field.accessibilityIdentifier = identifier
        field.accessibilityLabel = label
        field.accessibilityValue = spoken
        // The row only ever takes the keyboard away; a tap on the field is what gives it.
        if !isFocused, field.isFirstResponder {
            DispatchQueue.main.async { field.resignFirstResponder() }
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextField, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? CountRow.fieldSide, height: proposal.height ?? CountRow.fieldHeight)
    }

    /// The body font with every digit the same width, as the row's own text.
    private static var font: UIFont {
        let body = UIFont.preferredFont(forTextStyle: .body)
        let descriptor = body.fontDescriptor.addingAttributes([.featureSettings: [[
            UIFontDescriptor.FeatureKey.type: kNumberSpacingType, UIFontDescriptor.FeatureKey.selector: kMonospacedNumbersSelector,
        ]]])
        return UIFontMetrics(forTextStyle: .body).scaledFont(for: UIFont(descriptor: descriptor, size: UIFont.systemFont(ofSize: 17).pointSize))
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: DigitField
        /// Nothing has been typed since the field was opened: the first digit takes the
        /// place of the number that is there instead of joining it. (Selecting the
        /// number would say the same, with two large handles over a single digit.)
        private var isFresh = false

        init(_ parent: DigitField) { self.parent = parent }

        func textFieldDidBeginEditing(_ field: UITextField) {
            parent.onBegin()
            isFresh = true
        }

        func textFieldDidEndEditing(_ field: UITextField) {
            parent.onEnd()
        }

        /// Every change passes through here before it is made, and is made by hand.
        func textField(_ field: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
            guard let proposed = CountEntry.proposed(current: field.text ?? "", range: range, replacement: string, isFresh: isFresh) else { return false }
            isFresh = false
            apply(proposed, to: field)
            return false
        }

        /// Whatever got in some other way (dictation writes straight into the field).
        @objc func edited(_ field: UITextField) {
            isFresh = false
            apply(field.text ?? "", to: field)
        }

        private func apply(_ proposed: String, to field: UITextField) {
            let text = parent.change(proposed)
            if field.text != text { field.text = text }
            let end = field.endOfDocument
            field.selectedTextRange = field.textRange(from: end, to: end)
        }

        func textFieldShouldReturn(_ field: UITextField) -> Bool { false }
    }
}

/// Cancel and Save, side by side as glass buttons: under the Widget tab's look while it
/// has unsaved changes, and over the keypad while a count is typed.
struct SaveCancelButtons: View {
    var cancelLabel = "Cancel"
    let cancelID: String
    let saveID: String
    let onCancel: () -> Void
    let onSave: () -> Void

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Button(action: onCancel) {
                Label("Cancel", systemImage: "arrow.uturn.backward")
                    .font(.headline)
                    .padding(.horizontal, Theme.Spacing.sm)
                    .frame(height: 40)
            }
            .buttonStyle(.glass)
            .accessibilityLabel(cancelLabel)
            .accessibilityIdentifier(cancelID)
            Button(action: onSave) {
                Label("Save", systemImage: "checkmark")
                    .font(.headline)
                    .padding(.horizontal, Theme.Spacing.md)
                    .frame(height: 40)
            }
            .buttonStyle(.glassProminent)
            .accessibilityIdentifier(saveID)
        }
    }
}

/// The bar over the keypad while a count is typed: Cancel puts back the count from before,
/// Save keeps the typed one. The screen's root shows it at its bottom edge, where the
/// keyboard pushes it up, in place of whatever bar it has there.
struct CountEditBar: View {
    @ObservedObject var session: CountEditSession

    var body: some View {
        SaveCancelButtons(cancelLabel: "Cancel typing", cancelID: "countCancel", saveID: "countSave") {
            session.cancel()
        } onSave: {
            session.save()
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Theme.Spacing.sm)
        .padding(.bottom, Theme.Spacing.md)
    }
}

/// Lies over the screen while a count is typed: a touch anywhere on it, a tap or the start
/// of a swipe, puts the keyboard away and the count back. It does not pass the touch on.
struct CountEditCatcher: View {
    @ObservedObject var session: CountEditSession

    var body: some View {
        if session.isEditing {
            Color.clear
                .contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 0).onChanged { _ in session.cancel() })
                .accessibilityHidden(true)
        }
    }
}
