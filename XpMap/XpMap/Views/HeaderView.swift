import SwiftUI

struct HeaderView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text("XpMap")
                    .font(.title2.weight(.semibold))
                Text("Active app: \(appModel.frontmostAppName) | Profile: \(appModel.activeProfileName)")
                    .foregroundStyle(.secondary)
                    .font(.callout)
                    .lineLimit(1)
            }

            Spacer()

            StatusBadge(
                title: appModel.hidService.statusText,
                systemImage: appModel.hidService.isConnected ? "dot.radiowaves.left.and.right" : "cable.connector.slash",
                tint: appModel.hidService.isConnected ? .green : .orange
            )

            StatusBadge(
                title: appModel.isAccessibilityTrusted ? "Accessibility Allowed" : "Accessibility Needed",
                systemImage: appModel.isAccessibilityTrusted ? "checkmark.shield" : "exclamationmark.shield",
                tint: appModel.isAccessibilityTrusted ? .green : .red
            )
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }
}

private struct StatusBadge: View {
    var title: String
    var systemImage: String
    var tint: Color

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.callout.weight(.medium))
            .lineLimit(1)
            .foregroundStyle(.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
