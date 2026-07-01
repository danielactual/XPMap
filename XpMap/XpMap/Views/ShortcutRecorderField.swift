import AppKit
import SwiftUI

struct ShortcutRecorderField: View {
    @Binding var input: String
    var actionKind: MappingActionKind
    var isEnabled: Bool

    @State private var isRecording = false

    var body: some View {
        HStack(spacing: 8) {
            Text(input.isEmpty ? "No input" : input)
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(input.isEmpty ? .secondary : .primary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
                .padding(.horizontal, 8)
                .background(fieldBackground)

            Button {
                isRecording = true
            } label: {
                Label(isRecording ? "Listening" : "Record", systemImage: isRecording ? "record.circle" : "keyboard")
                    .frame(width: 92)
            }
            .disabled(!isEnabled)
        }
        .overlay(alignment: .topLeading) {
            ShortcutRecorderCaptureView(
                input: $input,
                isRecording: $isRecording,
                allowsModifierOnly: actionKind == .modifier
            )
            .frame(width: 1, height: 1)
            .opacity(0.01)
            .allowsHitTesting(false)
        }
    }

    private var fieldBackground: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(Color(nsColor: .textBackgroundColor))
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(isRecording ? Color.accentColor : Color(nsColor: .separatorColor), lineWidth: isRecording ? 2 : 1)
            }
    }
}

private struct ShortcutRecorderCaptureView: NSViewRepresentable {
    @Binding var input: String
    @Binding var isRecording: Bool
    var allowsModifierOnly: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(input: $input, isRecording: $isRecording)
    }

    func makeNSView(context: Context) -> RecorderView {
        let view = RecorderView()
        view.onCapture = { value in
            context.coordinator.capture(value)
        }
        view.onCancel = {
            context.coordinator.cancel()
        }
        return view
    }

    func updateNSView(_ nsView: RecorderView, context: Context) {
        context.coordinator.input = $input
        context.coordinator.isRecording = $isRecording
        nsView.allowsModifierOnly = allowsModifierOnly
        nsView.isRecording = isRecording

        if isRecording {
            DispatchQueue.main.async {
                nsView.window?.makeFirstResponder(nsView)
            }
        } else if nsView.window?.firstResponder === nsView {
            DispatchQueue.main.async {
                nsView.window?.makeFirstResponder(nil)
            }
        }
    }

    final class Coordinator {
        var input: Binding<String>
        var isRecording: Binding<Bool>

        init(input: Binding<String>, isRecording: Binding<Bool>) {
            self.input = input
            self.isRecording = isRecording
        }

        func capture(_ value: String) {
            input.wrappedValue = value
            isRecording.wrappedValue = false
        }

        func cancel() {
            isRecording.wrappedValue = false
        }
    }

    final class RecorderView: NSView {
        var allowsModifierOnly = false
        var isRecording = false
        var onCapture: ((String) -> Void)?
        var onCancel: (() -> Void)?

        override var acceptsFirstResponder: Bool { true }

        override func performKeyEquivalent(with event: NSEvent) -> Bool {
            guard isRecording, event.type == .keyDown else {
                return super.performKeyEquivalent(with: event)
            }

            captureKeyEvent(event)
            return true
        }

        override func keyDown(with event: NSEvent) {
            guard isRecording else {
                super.keyDown(with: event)
                return
            }

            captureKeyEvent(event)
        }

        override func flagsChanged(with event: NSEvent) {
            guard isRecording else {
                super.flagsChanged(with: event)
                return
            }

            guard allowsModifierOnly else { return }
            let modifiers = modifiers(from: event.modifierFlags)
            guard let value = KeyComboParser.displayString(keyCode: nil, modifiers: modifiers) else { return }
            onCapture?(value)
        }

        private func captureKeyEvent(_ event: NSEvent) {
            if event.keyCode == 53 {
                onCancel?()
                return
            }

            guard let value = shortcutString(for: event) else {
                NSSound.beep()
                return
            }

            onCapture?(value)
        }

        private func shortcutString(for event: NSEvent) -> String? {
            let modifiers = modifiers(from: event.modifierFlags)
            return KeyComboParser.displayString(keyCode: CGKeyCode(event.keyCode), modifiers: modifiers)
        }

        private func modifiers(from flags: NSEvent.ModifierFlags) -> Set<ModifierKey> {
            let deviceIndependentFlags = flags.intersection(.deviceIndependentFlagsMask)
            var modifiers = Set<ModifierKey>()

            if deviceIndependentFlags.contains(.command) {
                modifiers.insert(.command)
            }

            if deviceIndependentFlags.contains(.shift) {
                modifiers.insert(.shift)
            }

            if deviceIndependentFlags.contains(.option) {
                modifiers.insert(.option)
            }

            if deviceIndependentFlags.contains(.control) {
                modifiers.insert(.control)
            }

            return modifiers
        }
    }
}
