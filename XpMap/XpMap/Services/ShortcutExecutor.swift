import ApplicationServices
import Foundation

@MainActor
final class ShortcutExecutor {
    private var modifierOwners: [RemoteControl: Set<ModifierKey>] = [:]

    func perform(_ action: MappingAction, for event: RemoteEvent) {
        switch action.kind {
        case .disabled:
            return
        case .shortcut:
            guard event.phase == .pressed || event.phase == .clicked else { return }
            guard let combo = KeyComboParser.parse(action.input) else { return }
            send(combo)
        case .modifier:
            guard let combo = KeyComboParser.parse(action.input) else { return }
            let modifiers = combo.modifiers
            switch event.phase {
            case .pressed:
                setModifierOwner(event.control, modifiers: modifiers)
            case .released:
                clearModifierOwner(event.control)
            case .clicked:
                tapModifiers(modifiers)
            }
        }
    }

    func releaseAllModifiers() {
        let currentlyActive = activeModifiers
        modifierOwners.removeAll()
        for modifier in ModifierKey.allCases.reversed() where currentlyActive.contains(modifier) {
            post(keyCode: modifier.keyCode, keyDown: false, flags: flags(for: activeModifiers))
        }
    }

    private var activeModifiers: Set<ModifierKey> {
        modifierOwners.values.reduce(into: Set<ModifierKey>()) { partialResult, modifiers in
            partialResult.formUnion(modifiers)
        }
    }

    private func setModifierOwner(_ owner: RemoteControl, modifiers: Set<ModifierKey>) {
        let before = activeModifiers
        modifierOwners[owner] = modifiers
        let after = activeModifiers
        pressChangedModifiers(from: before, to: after)
    }

    private func clearModifierOwner(_ owner: RemoteControl) {
        let before = activeModifiers
        modifierOwners.removeValue(forKey: owner)
        let after = activeModifiers
        pressChangedModifiers(from: before, to: after)
    }

    private func pressChangedModifiers(from before: Set<ModifierKey>, to after: Set<ModifierKey>) {
        for modifier in ModifierKey.allCases where after.contains(modifier) && !before.contains(modifier) {
            post(keyCode: modifier.keyCode, keyDown: true, flags: flags(for: after))
        }

        for modifier in ModifierKey.allCases.reversed() where before.contains(modifier) && !after.contains(modifier) {
            post(keyCode: modifier.keyCode, keyDown: false, flags: flags(for: after))
        }
    }

    private func send(_ combo: ParsedKeyCombo) {
        let alreadyHeld = activeModifiers
        var temporaryHeld = alreadyHeld
        let temporaryModifiers = combo.modifiers.subtracting(alreadyHeld)

        for modifier in ModifierKey.allCases where temporaryModifiers.contains(modifier) {
            temporaryHeld.insert(modifier)
            post(keyCode: modifier.keyCode, keyDown: true, flags: flags(for: temporaryHeld))
        }

        if let keyCode = combo.keyCode {
            let eventFlags = flags(for: temporaryHeld)
            post(keyCode: keyCode, keyDown: true, flags: eventFlags)
            post(keyCode: keyCode, keyDown: false, flags: eventFlags)
        }

        for modifier in ModifierKey.allCases.reversed() where temporaryModifiers.contains(modifier) {
            temporaryHeld.remove(modifier)
            post(keyCode: modifier.keyCode, keyDown: false, flags: flags(for: temporaryHeld))
        }
    }

    private func tapModifiers(_ modifiers: Set<ModifierKey>) {
        guard !modifiers.isEmpty else { return }
        let before = activeModifiers
        let temporaryModifiers = modifiers.subtracting(before)
        var held = before

        for modifier in ModifierKey.allCases where temporaryModifiers.contains(modifier) {
            held.insert(modifier)
            post(keyCode: modifier.keyCode, keyDown: true, flags: flags(for: held))
        }

        for modifier in ModifierKey.allCases.reversed() where temporaryModifiers.contains(modifier) {
            held.remove(modifier)
            post(keyCode: modifier.keyCode, keyDown: false, flags: flags(for: held))
        }
    }

    private func flags(for modifiers: Set<ModifierKey>) -> CGEventFlags {
        modifiers.reduce(CGEventFlags()) { partialResult, modifier in
            partialResult.union(modifier.flag)
        }
    }

    private func post(keyCode: CGKeyCode, keyDown: Bool, flags: CGEventFlags) {
        let source = CGEventSource(stateID: .hidSystemState)
        guard let event = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: keyDown) else {
            return
        }

        event.flags = flags
        event.post(tap: .cghidEventTap)
    }
}
