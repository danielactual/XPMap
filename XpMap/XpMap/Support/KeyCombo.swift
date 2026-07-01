import ApplicationServices
import Foundation

enum ModifierKey: String, CaseIterable, Codable, Hashable, Identifiable {
    case command
    case shift
    case option
    case control

    var id: String { rawValue }

    var title: String {
        switch self {
        case .command: "Command"
        case .shift: "Shift"
        case .option: "Option"
        case .control: "Control"
        }
    }

    var token: String {
        switch self {
        case .command: "cmd"
        case .shift: "shift"
        case .option: "option"
        case .control: "control"
        }
    }

    var keyCode: CGKeyCode {
        switch self {
        case .command: 55
        case .shift: 56
        case .option: 58
        case .control: 59
        }
    }

    var flag: CGEventFlags {
        switch self {
        case .command: .maskCommand
        case .shift: .maskShift
        case .option: .maskAlternate
        case .control: .maskControl
        }
    }
}

struct ParsedKeyCombo: Hashable {
    var keyCode: CGKeyCode?
    var keyLabel: String?
    var modifiers: Set<ModifierKey>

    var isModifierOnly: Bool {
        keyCode == nil && !modifiers.isEmpty
    }

    var displayString: String {
        let orderedModifiers = ModifierKey.allCases.filter { modifiers.contains($0) }.map(\.token)
        if let keyLabel {
            return (orderedModifiers + [keyLabel]).joined(separator: "+")
        }

        return orderedModifiers.joined(separator: "+")
    }
}

enum KeyComboParser {
    static func parse(_ input: String) -> ParsedKeyCombo? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let tokens = trimmed
            .split(separator: "+", omittingEmptySubsequences: true)
            .map { normalize(String($0)) }
            .filter { !$0.isEmpty }

        guard !tokens.isEmpty else { return nil }

        var modifiers = Set<ModifierKey>()
        var keyCode: CGKeyCode?
        var keyLabel: String?

        for token in tokens {
            if let modifier = modifierLookup[token] {
                modifiers.insert(modifier)
                continue
            }

            guard keyCode == nil, let key = keyLookup[token] else {
                return nil
            }

            keyCode = key.code
            keyLabel = key.label
        }

        guard keyCode != nil || !modifiers.isEmpty else { return nil }
        return ParsedKeyCombo(keyCode: keyCode, keyLabel: keyLabel, modifiers: modifiers)
    }

    static func normalizedDisplay(_ input: String) -> String {
        parse(input)?.displayString ?? input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func displayString(keyCode: CGKeyCode?, modifiers: Set<ModifierKey>) -> String? {
        let keyLabel = keyCode.flatMap { label(for: $0) }
        guard keyCode == nil || keyLabel != nil else { return nil }
        guard keyLabel != nil || !modifiers.isEmpty else { return nil }
        return ParsedKeyCombo(keyCode: keyCode, keyLabel: keyLabel, modifiers: modifiers).displayString
    }

    static func label(for keyCode: CGKeyCode) -> String? {
        keyCodeLookup[keyCode]
    }

    private static func normalize(_ token: String) -> String {
        var value = token
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        if value.hasPrefix("[") && value.hasSuffix("]") && value.count > 2 {
            value.removeFirst()
            value.removeLast()
        }

        return value
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "_", with: "")
    }

    private static let modifierLookup: [String: ModifierKey] = [
        "cmd": .command,
        "command": .command,
        "meta": .command,
        "win": .command,
        "shift": .shift,
        "shft": .shift,
        "option": .option,
        "opt": .option,
        "alt": .option,
        "control": .control,
        "ctrl": .control,
        "ctl": .control
    ]

    private static let keyLookup: [String: (code: CGKeyCode, label: String)] = {
        var keys: [String: (CGKeyCode, String)] = [
            "a": (0, "a"), "s": (1, "s"), "d": (2, "d"), "f": (3, "f"),
            "h": (4, "h"), "g": (5, "g"), "z": (6, "z"), "x": (7, "x"),
            "c": (8, "c"), "v": (9, "v"), "b": (11, "b"), "q": (12, "q"),
            "w": (13, "w"), "e": (14, "e"), "r": (15, "r"), "y": (16, "y"),
            "t": (17, "t"), "1": (18, "1"), "2": (19, "2"), "3": (20, "3"),
            "4": (21, "4"), "6": (22, "6"), "5": (23, "5"), "=": (24, "="),
            "equal": (24, "="), "equals": (24, "="), "9": (25, "9"), "7": (26, "7"),
            "-": (27, "-"), "minus": (27, "-"), "8": (28, "8"), "0": (29, "0"),
            "]": (30, "]"), "rightbracket": (30, "]"), "o": (31, "o"), "u": (32, "u"),
            "[": (33, "["), "leftbracket": (33, "["), "i": (34, "i"), "p": (35, "p"),
            "l": (37, "l"), "j": (38, "j"), "'": (39, "'"), "quote": (39, "'"),
            "apostrophe": (39, "'"), "k": (40, "k"), ";": (41, ";"), "semicolon": (41, ";"),
            "\\": (42, "\\"), "backslash": (42, "\\"), ",": (43, ","), "comma": (43, ","),
            "/": (44, "/"), "slash": (44, "/"), "n": (45, "n"), "m": (46, "m"),
            ".": (47, "."), "period": (47, "."), "dot": (47, "."), "`": (50, "`"),
            "grave": (50, "`"), "return": (36, "return"), "enter": (36, "return"),
            "tab": (48, "tab"), "space": (49, "space"), "delete": (51, "delete"),
            "backspace": (51, "delete"), "escape": (53, "escape"), "esc": (53, "escape"),
            "left": (123, "left"), "leftarrow": (123, "left"), "right": (124, "right"),
            "rightarrow": (124, "right"), "down": (125, "down"), "downarrow": (125, "down"),
            "up": (126, "up"), "uparrow": (126, "up")
        ]

        for index in 1...20 {
            keys["f\(index)"] = (CGKeyCode(121 + index), "f\(index)")
        }

        keys["f1"] = (122, "f1")
        keys["f2"] = (120, "f2")
        keys["f3"] = (99, "f3")
        keys["f4"] = (118, "f4")
        keys["f5"] = (96, "f5")
        keys["f6"] = (97, "f6")
        keys["f7"] = (98, "f7")
        keys["f8"] = (100, "f8")
        keys["f9"] = (101, "f9")
        keys["f10"] = (109, "f10")
        keys["f11"] = (103, "f11")
        keys["f12"] = (111, "f12")
        keys["f13"] = (105, "f13")
        keys["f14"] = (107, "f14")
        keys["f15"] = (113, "f15")
        keys["f16"] = (106, "f16")
        keys["f17"] = (64, "f17")
        keys["f18"] = (79, "f18")
        keys["f19"] = (80, "f19")
        keys["f20"] = (90, "f20")

        return keys
    }()

    private static let keyCodeLookup: [CGKeyCode: String] = {
        keyLookup.reduce(into: [CGKeyCode: String]()) { partialResult, entry in
            let key = entry.value
            partialResult[key.code] = key.label
        }
    }()
}
