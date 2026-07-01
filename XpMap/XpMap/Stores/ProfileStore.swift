import Combine
import Foundation

@MainActor
final class ProfileStore: ObservableObject {
    @Published private(set) var profiles: [MappingProfile] = []
    @Published var selectedProfileID: UUID?
    @Published var lastError: String?

    private let fileManager: FileManager
    private let profilesURL: URL

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
        let supportURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.homeDirectoryForCurrentUser
        self.profilesURL = supportURL.appendingPathComponent("XpMap", isDirectory: true).appendingPathComponent("profiles.json")
        load()
    }

    var selectedProfile: MappingProfile? {
        guard let selectedProfileID else { return profiles.first }
        return profiles.first { $0.id == selectedProfileID } ?? profiles.first
    }

    var globalProfile: MappingProfile {
        profiles.first { $0.isGlobal } ?? Self.defaultGlobalProfile()
    }

    func action(for control: RemoteControl, bundleIdentifier: String?) -> MappingAction {
        if let bundleIdentifier,
           let profile = profiles.first(where: { $0.bundleIdentifier == bundleIdentifier }),
           let action = profile.mappings[control.rawValue] {
            return action
        }

        return globalProfile.action(for: control)
    }

    func setAction(_ action: MappingAction, for control: RemoteControl, in profileID: UUID) {
        guard let index = profiles.firstIndex(where: { $0.id == profileID }) else { return }
        profiles[index].mappings[control.rawValue] = action
        save()
    }

    func addProfile(name: String, bundleIdentifier: String?) {
        if let bundleIdentifier,
           let existing = profiles.first(where: { $0.bundleIdentifier == bundleIdentifier }) {
            selectedProfileID = existing.id
            return
        }

        let profile = MappingProfile(name: name, bundleIdentifier: bundleIdentifier)
        profiles.append(profile)
        selectedProfileID = profile.id
        save()
    }

    func deleteSelectedProfile() {
        guard let selectedProfileID,
              let profile = selectedProfile,
              !profile.isGlobal else {
            return
        }

        profiles.removeAll { $0.id == selectedProfileID }
        self.selectedProfileID = profiles.first?.id
        save()
    }

    func load() {
        do {
            guard fileManager.fileExists(atPath: profilesURL.path) else {
                profiles = [Self.defaultGlobalProfile()]
                selectedProfileID = profiles.first?.id
                save()
                return
            }

            let data = try Data(contentsOf: profilesURL)
            let document = try JSONDecoder().decode(ProfileDocument.self, from: data)
            profiles = document.profiles.isEmpty ? [Self.defaultGlobalProfile()] : document.profiles

            if !profiles.contains(where: \.isGlobal) {
                profiles.insert(Self.defaultGlobalProfile(), at: 0)
            }

            selectedProfileID = profiles.first?.id
            lastError = nil
        } catch {
            profiles = [Self.defaultGlobalProfile()]
            selectedProfileID = profiles.first?.id
            lastError = "Could not load profiles: \(error.localizedDescription)"
        }
    }

    func save() {
        do {
            try ensureDirectory()
            let document = ProfileDocument(version: 1, profiles: profiles)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(document)
            try data.write(to: profilesURL, options: .atomic)
            lastError = nil
        } catch {
            lastError = "Could not save profiles: \(error.localizedDescription)"
        }
    }

    func exportProfiles(to url: URL) {
        do {
            let document = ProfileDocument(version: 1, profiles: profiles)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(document)
            try data.write(to: url, options: .atomic)
            lastError = nil
        } catch {
            lastError = "Could not export profiles: \(error.localizedDescription)"
        }
    }

    func importProfiles(from url: URL) {
        do {
            let data = try Data(contentsOf: url)
            let document = try JSONDecoder().decode(ProfileDocument.self, from: data)
            profiles = document.profiles.isEmpty ? [Self.defaultGlobalProfile()] : document.profiles

            if !profiles.contains(where: \.isGlobal) {
                profiles.insert(Self.defaultGlobalProfile(), at: 0)
            }

            selectedProfileID = profiles.first?.id
            save()
            lastError = nil
        } catch {
            lastError = "Could not import profiles: \(error.localizedDescription)"
        }
    }

    private func ensureDirectory() throws {
        let directory = profilesURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private static func defaultGlobalProfile() -> MappingProfile {
        MappingProfile(
            name: "Global",
            bundleIdentifier: nil,
            mappings: [
                RemoteControl.k1.rawValue: MappingAction(kind: .shortcut, input: "shift+cmd+option+c", nickname: "Chord C"),
                RemoteControl.k2.rawValue: MappingAction(kind: .shortcut, input: "q", nickname: "Q"),
                RemoteControl.k3.rawValue: MappingAction(kind: .shortcut, input: "k", nickname: "K"),
                RemoteControl.k4.rawValue: MappingAction(kind: .modifier, input: "option", nickname: "Option Hold"),
                RemoteControl.dialClockwise.rawValue: MappingAction(kind: .shortcut, input: "right", nickname: "Next"),
                RemoteControl.dialCounterClockwise.rawValue: MappingAction(kind: .shortcut, input: "shift+left", nickname: "Back")
            ]
        )
    }
}
