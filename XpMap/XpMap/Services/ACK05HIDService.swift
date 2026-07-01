import Combine
import Foundation
import IOKit.hid

@MainActor
final class ACK05HIDService: ObservableObject {
    nonisolated static let vendorID = 0x28BD
    nonisolated static let productID = 0x0202
    nonisolated static let rawUsagePage = 0xFF0A
    nonisolated static let rawUsage = 0x0001

    @Published private(set) var isConnected = false
    @Published private(set) var statusText = "Not scanning"
    @Published private(set) var discoveredDevices: [HIDDeviceSummary] = []
    @Published private(set) var diagnostics: [DiagnosticEvent] = []

    var onRemoteEvent: ((RemoteEvent) -> Void)?

    private var manager: IOHIDManager?
    private var activeDevice: IOHIDDevice?
    private var inputReport: UnsafeMutablePointer<UInt8>?
    private var previousButtonState = Set<RemoteControl>()
    private var previousUnmappedState: [UInt8]?

    deinit {
        inputReport?.deallocate()
    }

    func start() {
        stop()

        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matching: [String: Any] = [
            kIOHIDVendorIDKey as String: Self.vendorID,
            kIOHIDProductIDKey as String: Self.productID
        ]

        IOHIDManagerSetDeviceMatching(manager, matching as CFDictionary)

        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(manager, { context, result, sender, device in
            ACK05HIDService.handleDeviceMatched(context: context, result: result, sender: sender, device: device)
        }, context)
        IOHIDManagerRegisterDeviceRemovalCallback(manager, { context, result, sender, device in
            ACK05HIDService.handleDeviceRemoved(context: context, result: result, sender: sender, device: device)
        }, context)
        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)

        let openResult = IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        self.manager = manager

        if openResult == kIOReturnSuccess {
            statusText = "Scanning for ACK05"
            appendDiagnostic("Scanning for ACK05 0x28BD:0x0202")
            refreshAttachedDevices()
        } else {
            statusText = "HID manager failed"
            appendDiagnostic("HID manager open failed: \(formatIOReturn(openResult))")
        }
    }

    func stop() {
        if let activeDevice {
            IOHIDDeviceUnscheduleFromRunLoop(activeDevice, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            IOHIDDeviceClose(activeDevice, IOOptionBits(kIOHIDOptionsTypeNone))
        }

        if let manager {
            IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        }

        activeDevice = nil
        manager = nil
        isConnected = false
        previousButtonState.removeAll()
        previousUnmappedState = nil
        inputReport?.deallocate()
        inputReport = nil
    }

    func refreshAttachedDevices() {
        guard let manager else {
            start()
            return
        }

        let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice> ?? []
        discoveredDevices = devices.map(Self.summary).sorted { lhs, rhs in
            (lhs.usagePage, lhs.usage, lhs.displayName) < (rhs.usagePage, rhs.usage, rhs.displayName)
        }

        if let rawDevice = devices.first(where: Self.isRawACK05Device) {
            connect(rawDevice)
        } else if devices.isEmpty {
            isConnected = false
            statusText = "ACK05 not detected"
            appendDiagnostic("No ACK05 HID interfaces found")
        } else {
            isConnected = false
            statusText = "ACK05 raw interface missing"
            appendDiagnostic("ACK05 found, but no vendor raw interface 0xFF0A/0x0001 was exposed")
        }
    }

    private func connect(_ device: IOHIDDevice) {
        if let activeDevice, CFEqual(activeDevice, device) {
            return
        }

        if let activeDevice {
            IOHIDDeviceUnscheduleFromRunLoop(activeDevice, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            IOHIDDeviceClose(activeDevice, IOOptionBits(kIOHIDOptionsTypeNone))
        }

        let openResult = IOHIDDeviceOpen(device, IOOptionBits(kIOHIDOptionsTypeNone))
        guard openResult == kIOReturnSuccess else {
            isConnected = false
            statusText = "ACK05 open failed"
            appendDiagnostic("ACK05 open failed: \(formatIOReturn(openResult))")
            return
        }

        activeDevice = device
        previousButtonState.removeAll()
        previousUnmappedState = nil

        sendInitializationPacket(to: device)

        inputReport?.deallocate()
        inputReport = UnsafeMutablePointer<UInt8>.allocate(capacity: 64)
        inputReport?.initialize(repeating: 0, count: 64)

        if let inputReport {
            IOHIDDeviceRegisterInputReportCallback(
                device,
                inputReport,
                64,
                { context, result, sender, type, reportID, report, reportLength in
                    ACK05HIDService.handleInputReportCallback(
                        context: context,
                        result: result,
                        sender: sender,
                        type: type,
                        reportID: reportID,
                        report: report,
                        reportLength: reportLength
                    )
                },
                Unmanaged.passUnretained(self).toOpaque()
            )
        }

        IOHIDDeviceScheduleWithRunLoop(device, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        isConnected = true
        statusText = "ACK05 connected"
        appendDiagnostic("Connected to \(Self.summary(device).displayName)")
    }

    private func disconnect(_ device: IOHIDDevice) {
        guard let activeDevice, CFEqual(activeDevice, device) else { return }

        IOHIDDeviceUnscheduleFromRunLoop(activeDevice, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDDeviceClose(activeDevice, IOOptionBits(kIOHIDOptionsTypeNone))
        self.activeDevice = nil
        isConnected = false
        previousButtonState.removeAll()
        previousUnmappedState = nil
        statusText = "ACK05 disconnected"
        appendDiagnostic("ACK05 disconnected")
    }

    private func sendInitializationPacket(to device: IOHIDDevice) {
        let report: [UInt8] = [0x02, 0xB0, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00]
        let result = report.withUnsafeBufferPointer { buffer in
            guard let baseAddress = buffer.baseAddress else {
                return kIOReturnError
            }

            return IOHIDDeviceSetReport(
                device,
                kIOHIDReportTypeOutput,
                CFIndex(0x02),
                baseAddress,
                report.count
            )
        }

        if result == kIOReturnSuccess {
            appendDiagnostic("Sent ACK05 raw bitmask initialization packet")
        } else {
            appendDiagnostic("Initialization packet failed: \(formatIOReturn(result))")
        }
    }

    private func handleInputReport(reportID: UInt32, raw: [UInt8]) {
        let normalized = normalizedReport(reportID: reportID, raw: raw)

        guard normalized.count > 7, normalized[1] == 0xF0 else {
            appendDiagnostic("Ignored HID report \(reportID)", rawReport: raw)
            return
        }

        appendDiagnostic("ACK05 report", rawReport: normalized)
        appendUnmappedControlChanges(from: normalized)

        let currentState = decodedControls(from: normalized)
        let currentButtons = currentState.filter { !$0.isDial }
        let dialControls = currentState.filter(\.isDial)

        for control in dialControls {
            emit(RemoteEvent(control: control, phase: .clicked, rawReport: normalized))
        }

        for control in currentButtons.subtracting(previousButtonState) {
            emit(RemoteEvent(control: control, phase: .pressed, rawReport: normalized))
        }

        for control in previousButtonState.subtracting(currentButtons) {
            emit(RemoteEvent(control: control, phase: .released, rawReport: normalized))
        }

        previousButtonState = currentButtons
    }

    private func normalizedReport(reportID: UInt32, raw: [UInt8]) -> [UInt8] {
        if raw.count > 7, raw[1] == 0xF0 {
            return raw
        }

        if reportID == 0x02, raw.count > 6, raw.first == 0xF0 {
            return [0x02] + raw
        }

        return raw
    }

    private func decodedControls(from report: [UInt8]) -> Set<RemoteControl> {
        var controls = Set<RemoteControl>()

        if report[2] & 0x01 != 0 { controls.insert(.k1) }
        if report[2] & 0x02 != 0 { controls.insert(.k2) }
        if report[2] & 0x04 != 0 { controls.insert(.k3) }
        if report[2] & 0x08 != 0 { controls.insert(.k4) }
        if report[2] & 0x10 != 0 { controls.insert(.k5) }
        if report[2] & 0x20 != 0 { controls.insert(.k6) }
        if report[2] & 0x40 != 0 { controls.insert(.k7) }
        if report[2] & 0x80 != 0 { controls.insert(.k8) }
        if report[3] & 0x01 != 0 { controls.insert(.k9) }
        if report[3] & 0x02 != 0 { controls.insert(.k10) }
        if report[7] & 0x01 != 0 { controls.insert(.dialClockwise) }
        if report[7] & 0x02 != 0 { controls.insert(.dialCounterClockwise) }

        return controls
    }

    private func appendUnmappedControlChanges(from report: [UInt8]) {
        let current = unmappedState(from: report)

        guard let previous = previousUnmappedState else {
            previousUnmappedState = current
            if current.contains(where: { $0 != 0 }) {
                appendDiagnostic("ACK05 report has unmapped control bits: \(unmappedSummary(current))", rawReport: report)
            }
            return
        }

        let changes = unmappedChanges(from: previous, to: current)
        if !changes.isEmpty {
            appendDiagnostic("Unmapped ACK05 control changed: \(changes.joined(separator: ", "))", rawReport: report)
        }

        previousUnmappedState = current
    }

    private func unmappedState(from report: [UInt8]) -> [UInt8] {
        report.enumerated().map { index, byte in
            byte & ~knownReportMask(at: index)
        }
    }

    private func unmappedChanges(from previous: [UInt8], to current: [UInt8]) -> [String] {
        let byteCount = max(previous.count, current.count)
        return (0..<byteCount).compactMap { index in
            let before = index < previous.count ? previous[index] : 0
            let after = index < current.count ? current[index] : 0
            let changedBits = before ^ after
            guard changedBits != 0 else { return nil }
            return String(format: "byte %d mask 0x%02X now 0x%02X", index, changedBits, after)
        }
    }

    private func unmappedSummary(_ state: [UInt8]) -> String {
        state.enumerated()
            .filter { _, byte in byte != 0 }
            .map { index, byte in String(format: "byte %d 0x%02X", index, byte) }
            .joined(separator: ", ")
    }

    private func knownReportMask(at index: Int) -> UInt8 {
        switch index {
        case 0, 1:
            0xFF
        case 2:
            0xFF
        case 3:
            0x03
        case 7:
            0x03
        default:
            0x00
        }
    }

    private func emit(_ event: RemoteEvent) {
        onRemoteEvent?(event)
    }

    private func appendDiagnostic(_ message: String, rawReport: [UInt8] = []) {
        diagnostics.insert(DiagnosticEvent(message: message, rawReport: rawReport), at: 0)
        if diagnostics.count > 120 {
            diagnostics.removeLast(diagnostics.count - 120)
        }
    }

    fileprivate nonisolated static func handleDeviceMatched(context: UnsafeMutableRawPointer?, result: IOReturn, sender: UnsafeMutableRawPointer?, device: IOHIDDevice) {
        guard let context else { return }
        let service = Unmanaged<ACK05HIDService>.fromOpaque(context).takeUnretainedValue()
        Task { @MainActor in
            service.discoveredDevices.append(ACK05HIDService.summary(device))
            if ACK05HIDService.isRawACK05Device(device) {
                service.connect(device)
            } else {
                let summary = ACK05HIDService.summary(device)
                service.appendDiagnostic("Saw ACK05 interface usage 0x\(String(format: "%04X", summary.usagePage))/0x\(String(format: "%04X", summary.usage))")
            }
        }
    }

    fileprivate nonisolated static func handleDeviceRemoved(context: UnsafeMutableRawPointer?, result: IOReturn, sender: UnsafeMutableRawPointer?, device: IOHIDDevice) {
        guard let context else { return }
        let service = Unmanaged<ACK05HIDService>.fromOpaque(context).takeUnretainedValue()
        Task { @MainActor in
            service.disconnect(device)
            service.refreshAttachedDevices()
        }
    }

    fileprivate nonisolated static func handleInputReportCallback(
        context: UnsafeMutableRawPointer?,
        result: IOReturn,
        sender: UnsafeMutableRawPointer?,
        type: IOHIDReportType,
        reportID: UInt32,
        report: UnsafeMutablePointer<UInt8>,
        reportLength: CFIndex
    ) {
        guard let context else { return }
        let service = Unmanaged<ACK05HIDService>.fromOpaque(context).takeUnretainedValue()
        let raw = Array(UnsafeBufferPointer(start: report, count: max(0, reportLength)))
        Task { @MainActor in
            service.handleInputReport(reportID: reportID, raw: raw)
        }
    }

    private nonisolated static func isRawACK05Device(_ device: IOHIDDevice) -> Bool {
        intProperty(device, key: kIOHIDVendorIDKey) == vendorID
            && intProperty(device, key: kIOHIDProductIDKey) == productID
            && intProperty(device, key: kIOHIDPrimaryUsagePageKey) == rawUsagePage
            && intProperty(device, key: kIOHIDPrimaryUsageKey) == rawUsage
    }

    private nonisolated static func summary(_ device: IOHIDDevice) -> HIDDeviceSummary {
        let vendorID = intProperty(device, key: kIOHIDVendorIDKey)
        let productID = intProperty(device, key: kIOHIDProductIDKey)
        let usagePage = intProperty(device, key: kIOHIDPrimaryUsagePageKey)
        let usage = intProperty(device, key: kIOHIDPrimaryUsageKey)
        let product = stringProperty(device, key: kIOHIDProductKey)
        let manufacturer = stringProperty(device, key: kIOHIDManufacturerKey)

        return HIDDeviceSummary(
            id: "\(vendorID)-\(productID)-\(usagePage)-\(usage)-\(product)",
            vendorID: vendorID,
            productID: productID,
            usagePage: usagePage,
            usage: usage,
            product: product,
            manufacturer: manufacturer
        )
    }

    private nonisolated static func intProperty(_ device: IOHIDDevice, key: String) -> Int {
        if let value = IOHIDDeviceGetProperty(device, key as CFString) as? NSNumber {
            return value.intValue
        }

        return 0
    }

    private nonisolated static func stringProperty(_ device: IOHIDDevice, key: String) -> String {
        IOHIDDeviceGetProperty(device, key as CFString) as? String ?? ""
    }

    private func formatIOReturn(_ result: IOReturn) -> String {
        String(format: "0x%08X", result)
    }
}
