import SwiftUI

struct AssignmentDetailView: View {
    @EnvironmentObject private var appModel: AppModel

    private var actionBinding: Binding<MappingAction> {
        appModel.bindingForSelectedAction()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(appModel.selectedControl.title)
                        .font(.headline.weight(.semibold))
                    Text(appModel.selectedProfile?.name ?? "Global")
                        .foregroundStyle(.secondary)
                        .font(.callout)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(actionBinding.wrappedValue.displayValue)
                        .font(.callout.weight(.medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(actionBinding.wrappedValue.commandValue)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }

            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 12) {
                GridRow {
                    Text("Nickname")
                        .foregroundStyle(.secondary)
                    TextField("Open palette", text: nicknameBinding)
                        .textFieldStyle(.roundedBorder)
                }

                GridRow {
                    Text("Action")
                        .foregroundStyle(.secondary)
                    Picker("Action", selection: kindBinding) {
                        ForEach(MappingActionKind.allCases) { kind in
                            Text(kind.title).tag(kind)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 190)
                }

                GridRow {
                    Text("Shortcut")
                        .foregroundStyle(.secondary)
                    TextField("shift+cmd+option+c", text: inputBinding)
                        .textFieldStyle(.roundedBorder)
                        .disabled(actionBinding.wrappedValue.kind == .disabled)
                        .onSubmit(normalizeInput)
                }

                GridRow {
                    Text("Record")
                        .foregroundStyle(.secondary)
                    ShortcutRecorderField(
                        input: inputBinding,
                        actionKind: actionBinding.wrappedValue.kind,
                        isEnabled: actionBinding.wrappedValue.kind != .disabled
                    )
                }
            }

            if let validationMessage {
                Label(validationMessage, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
                    .font(.callout)
            }

            HStack(spacing: 8) {
                Button {
                    normalizeInput()
                } label: {
                    Label("Normalize", systemImage: "textformat")
                }
                .disabled(actionBinding.wrappedValue.kind == .disabled)

                Button {
                    actionBinding.wrappedValue = .disabled
                } label: {
                    Label("Clear", systemImage: "xmark.circle")
                }
            }
            .buttonStyle(.bordered)
        }
        .padding(14)
    }

    private var kindBinding: Binding<MappingActionKind> {
        Binding(
            get: { actionBinding.wrappedValue.kind },
            set: { newKind in
                var action = actionBinding.wrappedValue
                action.kind = newKind
                if newKind == .disabled {
                    action.input = ""
                }
                actionBinding.wrappedValue = action
            }
        )
    }

    private var inputBinding: Binding<String> {
        Binding(
            get: { actionBinding.wrappedValue.input },
            set: { newInput in
                var action = actionBinding.wrappedValue
                action.input = newInput
                actionBinding.wrappedValue = action
            }
        )
    }

    private var nicknameBinding: Binding<String> {
        Binding(
            get: { actionBinding.wrappedValue.nickname },
            set: { newNickname in
                var action = actionBinding.wrappedValue
                action.nickname = newNickname
                actionBinding.wrappedValue = action
            }
        )
    }

    private var validationMessage: String? {
        let action = actionBinding.wrappedValue
        guard action.kind != .disabled else { return nil }
        guard let combo = KeyComboParser.parse(action.input) else {
            return "Shortcut could not be parsed."
        }

        if action.kind == .modifier {
            if combo.modifiers.isEmpty {
                return "Modifier actions need command, shift, option, or control."
            }

            if combo.keyCode != nil {
                return "Modifier actions hold only the modifier portion."
            }
        }

        return nil
    }

    private func normalizeInput() {
        var action = actionBinding.wrappedValue
        action.input = KeyComboParser.normalizedDisplay(action.input)
        actionBinding.wrappedValue = action
    }
}
