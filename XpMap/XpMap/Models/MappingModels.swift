import Foundation

enum RemoteControl: String, CaseIterable, Codable, Hashable, Identifiable {
    case k1
    case k2
    case k3
    case k4
    case k5
    case k6
    case k7
    case k8
    case k9
    case k10
    case dialClockwise
    case dialCounterClockwise

    var id: String { rawValue }

    var title: String {
        switch self {
        case .k1: "K1"
        case .k2: "K2"
        case .k3: "K3"
        case .k4: "K4"
        case .k5: "K5"
        case .k6: "K6"
        case .k7: "K7"
        case .k8: "K8"
        case .k9: "K9"
        case .k10: "K10"
        case .dialClockwise: "Dial CW"
        case .dialCounterClockwise: "Dial CCW"
        }
    }

    var shortTitle: String {
        switch self {
        case .dialClockwise: "CW"
        case .dialCounterClockwise: "CCW"
        default: title
        }
    }

    var isDial: Bool {
        self == .dialClockwise || self == .dialCounterClockwise
    }
}

enum RemoteEventPhase: String, Codable {
    case pressed
    case released
    case clicked
}

struct RemoteEvent: Identifiable, Hashable {
    let id = UUID()
    var control: RemoteControl
    var phase: RemoteEventPhase
    var rawReport: [UInt8]
    var timestamp: Date = Date()
}

enum MappingActionKind: String, CaseIterable, Codable, Identifiable {
    case disabled
    case shortcut
    case modifier

    var id: String { rawValue }

    var title: String {
        switch self {
        case .disabled: "Disabled"
        case .shortcut: "Shortcut"
        case .modifier: "Hold Modifier"
        }
    }
}

struct MappingAction: Codable, Equatable {
    var kind: MappingActionKind
    var input: String
    var nickname: String

    init(kind: MappingActionKind, input: String, nickname: String = "") {
        self.kind = kind
        self.input = input
        self.nickname = nickname
    }

    static let disabled = MappingAction(kind: .disabled, input: "")

    var displayValue: String {
        let cleanNickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanNickname.isEmpty {
            return cleanNickname
        }

        if kind == .disabled || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Unassigned"
        }

        return input
    }

    var commandValue: String {
        if kind == .disabled || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "No command"
        }

        return input
    }

    var diagnosticValue: String {
        let display = displayValue
        let command = commandValue
        if display != command && command != "No command" {
            return "\(display) [\(command)]"
        }

        return display
    }

    enum CodingKeys: String, CodingKey {
        case kind
        case input
        case nickname
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        kind = try container.decode(MappingActionKind.self, forKey: .kind)
        input = try container.decode(String.self, forKey: .input)
        nickname = try container.decodeIfPresent(String.self, forKey: .nickname) ?? ""
    }
}

struct MappingProfile: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var bundleIdentifier: String?
    var mappings: [String: MappingAction]

    init(
        id: UUID = UUID(),
        name: String,
        bundleIdentifier: String?,
        mappings: [String: MappingAction] = [:]
    ) {
        self.id = id
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.mappings = mappings
    }

    var isGlobal: Bool {
        bundleIdentifier == nil
    }

    func action(for control: RemoteControl) -> MappingAction {
        mappings[control.rawValue] ?? .disabled
    }
}

struct ProfileDocument: Codable {
    var version: Int
    var profiles: [MappingProfile]
}

struct DiagnosticEvent: Identifiable, Hashable {
    let id = UUID()
    var timestamp: Date = Date()
    var message: String
    var rawReport: [UInt8] = []

    var rawHex: String {
        rawReport.map { String(format: "%02X", $0) }.joined(separator: " ")
    }
}

struct HIDDeviceSummary: Identifiable, Hashable {
    var id: String
    var vendorID: Int
    var productID: Int
    var usagePage: Int
    var usage: Int
    var product: String
    var manufacturer: String

    var displayName: String {
        if product.isEmpty {
            return String(format: "0x%04X:0x%04X usage 0x%04X/0x%04X", vendorID, productID, usagePage, usage)
        }

        return product
    }
}
