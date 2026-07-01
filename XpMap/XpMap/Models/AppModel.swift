import AppKit
import ApplicationServices
import Combine
import Foundation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class AppModel: ObservableObject {
    let store: ProfileStore
    let hidService: ACK05HIDService

    @Published var selectedControl: RemoteControl = .k1
    @Published private(set) var frontmostAppName = "Unknown"
    @Published private(set) var frontmostBundleIdentifier: String?
    @Published private(set) var isAccessibilityTrusted = AXIsProcessTrusted()
    @Published private(set) var actionDiagnostics: [DiagnosticEvent] = []

    private let shortcutExecutor = ShortcutExecutor()
    private var cancellables = Set<AnyCancellable>()
    private var frontmostTimer: Timer?

    init(startHardware: Bool = true) {
        self.store = ProfileStore()
        self.hidService = ACK05HIDService()
        configure(startHardware: startHardware)
    }

    init(store: ProfileStore, hidService: ACK05HIDService, startHardware: Bool = true) {
        self.store = store
        self.hidService = hidService
        configure(startHardware: startHardware)
    }

    private func configure(startHardware: Bool) {

        store.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)

        hidService.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)

        hidService.onRemoteEvent = { [weak self] event in
            self?.handle(event)
        }

        updateFrontmostApplication()

        if startHardware {
            hidService.start()
            frontmostTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.updateFrontmostApplication()
                    self.refreshAccessibilityStatus()
                }
            }
        }
    }

    deinit {
        frontmostTimer?.invalidate()
    }

    static var preview: AppModel {
        AppModel(startHardware: false)
    }

    var selectedProfile: MappingProfile? {
        store.selectedProfile
    }

    var activeProfileName: String {
        if let frontmostBundleIdentifier,
           let profile = store.profiles.first(where: { $0.bundleIdentifier == frontmostBundleIdentifier }) {
            return profile.name
        }

        return store.globalProfile.name
    }

    func bindingForSelectedAction() -> Binding<MappingAction> {
        Binding(
            get: { [weak self] in
                guard let self, let profile = self.selectedProfile else { return .disabled }
                return profile.action(for: self.selectedControl)
            },
            set: { [weak self] newAction in
                guard let self, let profile = self.selectedProfile else { return }
                self.store.setAction(newAction, for: self.selectedControl, in: profile.id)
            }
        )
    }

    func refreshDevice() {
        hidService.refreshAttachedDevices()
    }

    func requestAccessibilityPermission() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
        refreshAccessibilityStatus()
    }

    func refreshAccessibilityStatus() {
        isAccessibilityTrusted = AXIsProcessTrusted()
    }

    func addProfileForFrontmostApp() {
        updateFrontmostApplication()
        guard let bundleIdentifier = frontmostBundleIdentifier else { return }
        store.addProfile(name: frontmostAppName, bundleIdentifier: bundleIdentifier)
    }

    func deleteSelectedProfile() {
        store.deleteSelectedProfile()
    }

    func exportProfiles() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "XpMap Profiles.json"
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let url = panel.url else { return }
        store.exportProfiles(to: url)
    }

    func importProfiles() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        guard panel.runModal() == .OK, let url = panel.url else { return }
        store.importProfiles(from: url)
    }

    private func handle(_ event: RemoteEvent) {
        updateFrontmostApplication()
        let action = store.action(for: event.control, bundleIdentifier: frontmostBundleIdentifier)
        shortcutExecutor.perform(action, for: event)
        appendActionDiagnostic("\(event.control.title) \(event.phase.rawValue) -> \(action.diagnosticValue)")
    }

    private func appendActionDiagnostic(_ message: String) {
        actionDiagnostics.insert(DiagnosticEvent(message: message), at: 0)
        if actionDiagnostics.count > 60 {
            actionDiagnostics.removeLast(actionDiagnostics.count - 60)
        }
    }

    private func updateFrontmostApplication() {
        guard let app = NSWorkspace.shared.frontmostApplication else {
            frontmostAppName = "Unknown"
            frontmostBundleIdentifier = nil
            return
        }

        frontmostAppName = app.localizedName ?? "Unknown"
        frontmostBundleIdentifier = app.bundleIdentifier
    }
}
