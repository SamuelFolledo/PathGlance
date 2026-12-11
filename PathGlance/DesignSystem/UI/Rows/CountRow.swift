import Combine
import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

// A row that sets a small whole number two ways, as the system's Print sheet sets its
// copies: a stepper, and beside it a field to type the number into.
//
//     CountRow(id: "copies", title: "Copies", note: "Up to 9", count: $copies, most: 9)
//
// The row never writes `count`. `count` is the saved number; what is typed or stepped is
// a pending number, held by the screen's `CountEditSession` (`CountDrafts`), and the
// field shows it. The screen's Save hands the pending numbers over; its Cancel forgets
// them. Cancel and Save belong to the screen, not the row: the screen's root owns the
// session, puts it in the environment and shows `CountEditBar` at its bottom edge while
// the keypad is up (see `ContentView`), and the Widget tab shows the same two buttons
// under its page while it is down (`LookSaveBar`).
//
// A touch anywhere else puts the keypad away, leaves the pending number in the field,
// and goes on to do what it would have done: nothing lies over the screen to catch it.
// The field watches the window's touches while it holds the keypad (`TouchWatcher`,
// `OutsideTouch`).
//
// The rules of what can be typed are `CountEntry`; what is pending and when Cancel and
// Save are offered is `CountDrafts`. Both are plain values and unit-tested.

/* TODO: iOS-69 CountRow, CountEntry/CountDrafts and the editing bar (SaveCancelButtons, CountEditBar, LookSaveBar) move to
   FolledoUI as a number row with a saved and a pending value. They depend on CountEditSession (an environment object the app's
   root makes) and on ContentView's bottom bar giving way to the bar while a count is typed: the package version must own that
   session and say where its Save/Cancel bar goes, with the words "Save" and "Cancel" as built-in actions (iOS-65). */
/// A count with its name, and a note under it when it has one, at the left and, at the
/// right, a bordered field holding what it is set to and then the system's stepper, the
/// way the Print sheet sets copies. Nothing in it is tinted. The field is as high as the
/// stepper and wide enough for the largest number, so nothing moves with the value.
struct CountRow: View {
    /// Names the row for tests; the field is "`id`-field".
    let id: String
    let title: String
    /// The grey line under the name; `nil` for a row that has none.
    let note: String?
    @Binding var count: Int
    let entry: CountEntry
    var isEnabled = true
    /// Called when typing starts and when it ends, so the screen can bring the row into view.
    var onEditing: (Bool) -> Void = { _ in }

    @EnvironmentObject private var session: CountEditSession

    init(id: String, title: String, note: String? = nil, count: Binding<Int>, most: Int, isEnabled: Bool = true,
         onEditing: @escaping (Bool) -> Void = { _ in }) {
        self.id = id
        self.title = title
        self.note = note
        _count = count
        entry = CountEntry(most: most)
        self.isEnabled = isEnabled
        self.onEditing = onEditing
    }

    /// The saved number: what Save last kept, and what everything but this row reads.
    private var saved: Int { entry.clamped(count) }
    /// The number the field shows: typed or stepped, saved or not.
    private var pending: Int { session.drafts.pending(id, saved: saved) }
    private var isTyping: Bool { session.owner == id }

    var body: some View {
        HStack(alignment: .center, spacing: CountRow.gap) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let note {
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // The pair takes the stepper's height, and the field fills it.
            HStack(spacing: CountRow.gap) {
                field
                    .frame(maxHeight: .infinity)
                // The stepper counts from the pending number and changes only that.
                Stepper(title, value: Binding { pending } set: { session.step(id, to: entry.clamped($0), saved: saved) }, in: 1...entry.most)
                    .labelsHidden()
                    .disabled(!isEnabled)
            }
            .fixedSize()
        }
        .padding(.vertical, 6)
        .overlay(alignment: .bottom) { Divider() }
        .accessibilityElement(children: .contain)
        .accessibilityValue(entry.editing(pending))
        .accessibilityIdentifier(id)
        .onChange(of: isTyping) { _, typing in onEditing(typing) }
    }

    /// The value, in a thin border that says it can be typed into.
    private var field: some View {
        // Never seen: the largest number holds the field's room.
        Text("\(entry.most)")
            .hidden()
            .accessibilityHidden(true)
            .monospacedDigit()
            .fixedSize()
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.vertical, Theme.Spacing.xs)
            .frame(minWidth: CountRow.boxWidth, maxHeight: .infinity)
            .overlay {
                RoundedRectangle(cornerRadius: CountRow.corner)
                    .strokeBorder(Color(.separator), lineWidth: CountRow.border)
            }
            .overlay {
                // What was typed, or the saved number: empty only while it is being typed into.
                DigitField(text: session.drafts.text(id, saved: saved), isFocused: isTyping, isEnabled: isEnabled,
                           label: title, identifier: "\(id)-field", barFrame: { session.shownBarFrame },
                           onBegin: { session.begin(id) }, onEnd: { session.end(id) }) { proposed in
                    let typed = entry.typed(proposed, from: session.drafts.text(id, saved: saved))
                    // Only the field changes. Nothing that reads the count hears of it until Save.
                    session.type(id, text: typed.text, saved: saved)
                    if typed.warns { CountRow.saysItChanged() }
                    return typed
                }
                // The box is narrow, so the row's name keeps its line; the field that takes
                // the touch is wider than the box, into the gaps at its sides.
                .padding(.horizontal, -CountRow.reach)
            }
    }

    /// The box round a single digit is this wide; the field takes touches `reach` further
    /// out at each side, a finger's width in all. Its height is the stepper's.
    ///
    /// The box, the stepper (94 points) and the two gaps leave the name what is left of
    /// the row: 196 points in a card on a 402-point phone. "Number of trains to show" is
    /// 192 points at the default text size, so it keeps one line. With a 36-point box and
    /// 12-point gaps the name had 184 and broke in two.
    static let boxWidth: CGFloat = 32
    static let reach: CGFloat = 6
    /// Between the name and the box, and between the box and the stepper.
    static let gap: CGFloat = Theme.Spacing.sm
    static let fieldSide: CGFloat = boxWidth + 2 * reach
    static let corner: CGFloat = 8
    static let border: CGFloat = 1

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
    let isEnabled: Bool
    let label: String
    let identifier: String
    /// Where Cancel and Save are while they show, in the window: a touch there is theirs.
    let barFrame: () -> CGRect?
    let onBegin: () -> Void
    let onEnd: () -> Void
    /// Handed the whole text as it would be after a change; returns what it becomes.
    let change: (String) -> CountEntry.Typed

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
        field.textColor = isEnabled ? .label : .secondaryLabel
        field.isEnabled = isEnabled
        field.accessibilityIdentifier = identifier
        field.accessibilityLabel = label
        // The row only ever takes the keyboard away; a tap on the field is what gives it.
        if !isFocused, field.isFirstResponder {
            DispatchQueue.main.async { field.resignFirstResponder() }
        }
    }

    static func dismantleUIView(_ field: UITextField, coordinator: Coordinator) {
        coordinator.stopWatching()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextField, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? CountRow.fieldSide, height: proposal.height ?? 32)
    }

    /// The body font with every digit the same width, as the row's own text.
    private static var font: UIFont {
        let body = UIFont.preferredFont(forTextStyle: .body)
        let descriptor = body.fontDescriptor.addingAttributes([.featureSettings: [[
            UIFontDescriptor.FeatureKey.type: kNumberSpacingType, UIFontDescriptor.FeatureKey.selector: kMonospacedNumbersSelector,
        ]]])
        return UIFontMetrics(forTextStyle: .body).scaledFont(for: UIFont(descriptor: descriptor, size: UIFont.systemFont(ofSize: 17).pointSize))
    }

    final class Coordinator: NSObject, UITextFieldDelegate, UIGestureRecognizerDelegate {
        var parent: DigitField
        /// Nothing has been typed since the field was opened: the first digit takes the
        /// place of the number that is there instead of joining it. (Selecting the
        /// number would say the same, with two large handles over a single digit.)
        private var isFresh = false
        /// Watches the window's touches while this field holds the keypad.
        private var watcher: TouchWatcher?
        private var outside = OutsideTouch()

        init(_ parent: DigitField) { self.parent = parent }

        func textFieldDidBeginEditing(_ field: UITextField) {
            parent.onBegin()
            isFresh = true
            watch(field)
        }

        func textFieldDidEndEditing(_ field: UITextField) {
            stopWatching()
            parent.onEnd()
        }

        /// Every change passes through here before it is made, and is made by hand.
        func textField(_ field: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
            guard let proposed = CountEntry.proposed(current: field.text ?? "", range: range, replacement: string, isFresh: isFresh) else { return false }
            apply(proposed, to: field)
            return false
        }

        /// Whatever got in some other way (dictation writes straight into the field).
        @objc func edited(_ field: UITextField) {
            apply(field.text ?? "", to: field)
        }

        private func apply(_ proposed: String, to field: UITextField) {
            let typed = parent.change(proposed)
            // A zero that was refused has typed nothing: the next digit still takes the
            // place of the number that is there.
            if !typed.refused { isFresh = false }
            if field.text != typed.text { field.text = typed.text }
            let end = field.endOfDocument
            field.selectedTextRange = field.textRange(from: end, to: end)
        }

        func textFieldShouldReturn(_ field: UITextField) -> Bool { false }

        // MARK: A touch anywhere else

        /// The touch is only watched, never taken: it goes on to whatever it landed on.
        private func watch(_ field: UITextField) {
            stopWatching()
            guard let window = field.window else { return }
            outside = OutsideTouch()
            let watcher = TouchWatcher { [weak self, weak field] phase, point in
                guard let self, let field else { return }
                let closes: Bool
                switch phase {
                case .began:
                    self.outside.began(at: point, field: field.convert(field.bounds, to: nil), bar: self.parent.barFrame())
                    closes = false
                case .moved: closes = self.outside.moved(to: point)
                case .ended: closes = self.outside.ended()
                }
                if closes { field.resignFirstResponder() }
            }
            watcher.delegate = self
            window.addGestureRecognizer(watcher)
            self.watcher = watcher
        }

        func stopWatching() {
            if let watcher { watcher.view?.removeGestureRecognizer(watcher) }
            watcher = nil
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}

/// Reports the first finger of every touch on the view it is added to, and never
/// recognizes anything: it takes no touch from a view, delays none, and makes no other
/// gesture wait or fail.
private final class TouchWatcher: UIGestureRecognizer {
    enum Phase { case began, moved, ended }

    private let report: (Phase, CGPoint) -> Void
    private weak var finger: UITouch?

    init(report: @escaping (Phase, CGPoint) -> Void) {
        self.report = report
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard finger == nil, let touch = touches.first else { return }
        finger = touch
        report(.began, touch.location(in: nil))
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        if let finger, touches.contains(finger) { report(.moved, finger.location(in: nil)) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { lifted(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { lifted(touches) }

    private func lifted(_ touches: Set<UITouch>) {
        guard let finger, touches.contains(finger) else { return }
        report(.ended, finger.location(in: nil))
        self.finger = nil
        state = .failed
    }

    override func reset() {
        finger = nil
    }

    override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
    override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }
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

/// Cancel and Save over the keypad while a count is typed. The screen's root lays it
/// over its bottom bar, whose room it takes (see `ContentView`), so the row being typed
/// into comes to rest once, where it will be when the buttons appear.
///
/// The buttons show only while there is something to save (`session.showsButtons`): a
/// pending number that is not the saved one, or a change of the screen's own. Until
/// then nothing is there, and a touch is the page's. They are the screen's Cancel and
/// Save: they do what the pair under the page does when the keypad is down.
struct CountEditBar: View {
    @ObservedObject var session: CountEditSession

    var body: some View {
        ZStack {
            if session.showsButtons {
                SaveCancelButtons(cancelLabel: "Cancel changes", cancelID: "countCancel", saveID: "countSave") {
                    session.cancel()
                } onSave: {
                    session.save()
                }
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { session.barFrame = $0 }
                .transition(.opacity)
            }
        }
        .animation(Theme.Motion.mark, value: session.showsButtons)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The Widget tab's Cancel and Save, over the bottom of the page while the look has
/// unsaved changes or a count has a pending number, and the keypad is down (with it up
/// they stand over it: `CountEditBar`). One pair for the whole tab: Save keeps the
/// pending numbers with every other change, Cancel drops them all.
///
/// It also tells the session what the tab's Save and Cancel do, whether the tab has
/// changes of its own, and when the saved numbers changed under the rows (`resetKey`:
/// another preset, or anything else that moved a count without a row), so that the tab
/// itself is not drawn again each time the keypad comes or goes.
struct LookSaveBar: View {
    let hasChanges: Bool
    /// Changes when a saved count or the preset in hand does.
    let resetKey: AnyHashable
    /// The pending numbers that differ, by row id, then the tab's own save.
    let onSave: ([String: Int]) -> Void
    let onCancel: () -> Void
    @EnvironmentObject private var counts: CountEditSession

    var body: some View {
        ZStack {
            if counts.showsButtons, !counts.isEditing {
                SaveCancelButtons(cancelLabel: "Cancel changes", cancelID: "cancelLook", saveID: "saveLook") {
                    counts.cancel()
                } onSave: {
                    counts.save()
                }
                .padding(.bottom, Theme.Spacing.md)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onAppear {
            counts.onSave = onSave
            counts.onCancel = onCancel
        }
        .onChange(of: hasChanges, initial: true) { _, has in counts.screenHasChanges = has }
        .onChange(of: resetKey) { counts.dropDrafts() }
    }
}
