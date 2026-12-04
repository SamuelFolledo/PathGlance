import Combine
import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

// A row that sets a small whole number two ways, as the system's Print sheet sets its
// copies: a stepper, and beside it a field to type the number into.
//
//     CountRow(id: "copies", title: "Copies", note: "Up to 9", count: $copies, most: 9)
//
// Typing happens with a numbers-only keypad. Cancel and Save stand over it once the field
// reads another number than the row's. The bar belongs to the screen, not the row: the
// screen's root owns a `CountEditSession`, puts it in the environment and shows
// `CountEditBar` at its bottom edge while `isEditing` (see `ContentView`).
//
// A touch anywhere else puts the keypad away, keeps the number, and goes on to do what it
// would have done: nothing lies over the screen to catch it. The field watches the
// window's touches while it holds the keypad (`TouchWatcher`, `OutsideTouch`).
//
// The rules of what can be typed and what a number becomes are `CountEntry`, which is
// plain values and is unit-tested.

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
    @State private var isTyping = false
    @State private var text = ""
    /// The count when typing began: what Cancel goes back to.
    @State private var before = 1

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

    private var value: Int { entry.clamped(count) }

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
                Stepper(title, value: Binding { value } set: { count = entry.clamped($0) }, in: 1...entry.most)
                    .labelsHidden()
                    .disabled(!isEnabled)
            }
            .fixedSize()
        }
        .padding(.vertical, 6)
        .overlay(alignment: .bottom) { Divider() }
        .accessibilityElement(children: .contain)
        .accessibilityValue(entry.editing(value))
        .accessibilityIdentifier(id)
        .onChange(of: count) { _, new in
            // The stepper moved while the field was open: the two stay in step.
            if isTyping, let inStep = entry.inStep(text: text, count: new) { show(inStep) }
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

    /// What the field reads while it is typed into. Cancel and Save are offered while
    /// that is not the row's number from before.
    private func show(_ new: String) {
        text = new
        session.changed(id, differs: entry.differs(new, before: before))
    }

    /// The field gave the keyboard up. If nobody said Save or Cancel (a touch elsewhere,
    /// the system put the keyboard away, another row's field was opened), the number in
    /// it is kept: only Cancel puts back the one from before.
    private func end() {
        if session.owner == id { session.save() }
        isTyping = false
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
                DigitField(text: isTyping ? text : entry.editing(value), isFocused: isTyping, isEnabled: isEnabled,
                           label: title, identifier: "\(id)-field", barFrame: { session.shownBarFrame }, onBegin: begin, onEnd: end) { proposed in
                    let typed = entry.typed(proposed, from: text)
                    show(typed.text)
                    // The widget's preview follows as the number is typed; Cancel puts it back.
                    if let value = typed.value { set(value) }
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

    /// Save, or typing ended any other way but Cancel: the typed number, held to what
    /// the row allows. An empty field keeps the number from before.
    private func save() {
        let saved = entry.saved(text, before: before)
        set(saved.value)
        text = entry.editing(saved.value)
        if saved.corrected { CountRow.saysItChanged() }
        isTyping = false
    }

    /// Cancel: the count from before the field was opened.
    private func cancel() {
        set(before)
        isTyping = false
    }

    /// Hands the count on only when it is another number. Whoever holds it tells
    /// everything that reads it to draw again, the same number or not: a keypad that
    /// closes with nothing changed must not redraw the screen.
    private func set(_ new: Int) {
        if count != new { count = new }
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

/// Cancel and Save over the keypad while a count is typed: Cancel puts back the count
/// from before, Save keeps the typed one. The screen's root lays it over its bottom bar,
/// whose room it takes (see `ContentView`), so the row being typed into comes to rest
/// once, where it will be when the buttons appear.
///
/// The buttons show only once the field reads another number than the row's
/// (`session.hasChange`). Until then nothing is there, and a touch is the page's.
struct CountEditBar: View {
    @ObservedObject var session: CountEditSession

    var body: some View {
        ZStack {
            if session.hasChange {
                SaveCancelButtons(cancelLabel: "Cancel typing", cancelID: "countCancel", saveID: "countSave") {
                    session.cancel()
                } onSave: {
                    session.save()
                }
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { session.barFrame = $0 }
                .transition(.opacity)
            }
        }
        .animation(Theme.Motion.mark, value: session.hasChange)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The Widget tab's own Cancel and Save, over the bottom of the page while a look has
/// unsaved changes. Not while a count is being typed: the keypad has its own. It watches
/// the typing itself, so the tab is not drawn again each time the keypad comes or goes.
struct LookSaveBar: View {
    let hasChanges: Bool
    let onCancel: () -> Void
    let onSave: () -> Void
    @EnvironmentObject private var counts: CountEditSession

    var body: some View {
        if hasChanges, !counts.isEditing {
            SaveCancelButtons(cancelLabel: "Cancel changes", cancelID: "cancelLook", saveID: "saveLook", onCancel: onCancel, onSave: onSave)
                .padding(.bottom, Theme.Spacing.md)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}
