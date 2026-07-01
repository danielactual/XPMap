import SwiftUI

struct ProfileSidebarView: View {
    @EnvironmentObject private var appModel: AppModel

    private var selection: Binding<UUID?> {
        Binding(
            get: { appModel.store.selectedProfileID },
            set: { appModel.store.selectedProfileID = $0 }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            List(selection: selection) {
                Section("Profiles") {
                    ForEach(appModel.store.profiles) { profile in
                        ProfileRow(profile: profile)
                            .tag(Optional(profile.id))
                    }
                }
            }
            .listStyle(.sidebar)

            Divider()

            VStack(spacing: 8) {
                HStack {
                    Button {
                        appModel.addProfileForFrontmostApp()
                    } label: {
                        Label("Front App", systemImage: "plus.app")
                    }

                    Button {
                        appModel.deleteSelectedProfile()
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                    .disabled(appModel.selectedProfile?.isGlobal != false)
                }

                HStack {
                    Button {
                        appModel.importProfiles()
                    } label: {
                        Label("Import", systemImage: "square.and.arrow.down")
                    }

                    Button {
                        appModel.exportProfiles()
                    } label: {
                        Label("Export", systemImage: "square.and.arrow.up")
                    }
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .padding(12)
        }
    }
}

private struct ProfileRow: View {
    var profile: MappingProfile

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(profile.name)
                    .lineLimit(1)
                if let bundleIdentifier = profile.bundleIdentifier {
                    Text(bundleIdentifier)
                        .foregroundStyle(.secondary)
                        .font(.caption)
                        .lineLimit(1)
                } else {
                    Text("All applications")
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
            }
        } icon: {
            Image(systemName: profile.isGlobal ? "globe" : "app.dashed")
        }
    }
}
