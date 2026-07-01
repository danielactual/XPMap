import SwiftUI

struct RemoteLayoutView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Remote")
                .font(.headline)

            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(nsColor: .underPageBackgroundColor))
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(.separator, lineWidth: 1)

                RemoteKeyButton(control: .dialCounterClockwise)
                    .frame(width: 72, height: 34)
                    .position(x: 48, y: 44)

                DialCenterView()
                    .frame(width: 64, height: 64)
                    .position(x: 48, y: 108)

                RemoteKeyButton(control: .dialClockwise)
                    .frame(width: 72, height: 34)
                    .position(x: 48, y: 172)

                RemoteKeyButton(control: .k1)
                    .frame(width: 56, height: 44)
                    .position(x: 120, y: 44)
                RemoteKeyButton(control: .k2)
                    .frame(width: 56, height: 44)
                    .position(x: 184, y: 44)
                RemoteKeyButton(control: .k3)
                    .frame(width: 56, height: 44)
                    .position(x: 248, y: 44)
                RemoteKeyButton(control: .k7)
                    .frame(width: 56, height: 104)
                    .position(x: 318, y: 76)

                RemoteKeyButton(control: .k4)
                    .frame(width: 56, height: 44)
                    .position(x: 120, y: 108)
                RemoteKeyButton(control: .k5)
                    .frame(width: 56, height: 44)
                    .position(x: 184, y: 108)
                RemoteKeyButton(control: .k6)
                    .frame(width: 56, height: 44)
                    .position(x: 248, y: 108)

                RemoteKeyButton(control: .k8)
                    .frame(width: 56, height: 44)
                    .position(x: 120, y: 172)
                RemoteKeyButton(control: .k9)
                    .frame(width: 120, height: 44)
                    .position(x: 216, y: 172)
                RemoteKeyButton(control: .k10)
                    .frame(width: 56, height: 44)
                    .position(x: 318, y: 172)
            }
            .frame(width: 370, height: 216)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(14)
    }
}

private struct RemoteKeyButton: View {
    @EnvironmentObject private var appModel: AppModel
    var control: RemoteControl

    private var action: MappingAction {
        appModel.selectedProfile?.action(for: control) ?? .disabled
    }

    private var isSelected: Bool {
        appModel.selectedControl == control
    }

    var body: some View {
        Button {
            appModel.selectedControl = control
        } label: {
            VStack(spacing: 3) {
                Text(control.shortTitle)
                    .font(.subheadline.weight(.semibold))
                Text(action.displayValue)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(backgroundShape)
        .overlay(borderShape)
    }

    private var backgroundShape: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(isSelected ? Color.accentColor.opacity(0.22) : Color(nsColor: .controlBackgroundColor))
    }

    private var borderShape: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .strokeBorder(isSelected ? Color.accentColor : Color(nsColor: .separatorColor), lineWidth: isSelected ? 2 : 1)
    }
}

private struct DialCenterView: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(Color(nsColor: .controlBackgroundColor))
            Circle()
                .strokeBorder(.separator, lineWidth: 1)
            Image(systemName: "dial.medium")
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(.secondary)
        }
    }
}
