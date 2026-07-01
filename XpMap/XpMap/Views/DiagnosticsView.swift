import Foundation
import SwiftUI

struct DiagnosticsView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        HStack(spacing: 0) {
            DiagnosticColumn(title: "Actions", events: appModel.actionDiagnostics)
            Divider()
            DiagnosticColumn(title: "HID", events: appModel.hidService.diagnostics)
            Divider()
            DeviceColumn(devices: appModel.hidService.discoveredDevices)
                .frame(width: 290)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

private struct DiagnosticColumn: View {
    var title: String
    var events: [DiagnosticEvent]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
                .padding(.horizontal, 10)
                .padding(.top, 8)

            if events.isEmpty {
                Text("No entries")
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
                Spacer(minLength: 0)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 5) {
                        ForEach(events) { event in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(event.message)
                                    .lineLimit(1)
                                if !event.rawHex.isEmpty {
                                    Text(event.rawHex)
                                        .font(.system(.caption2, design: .monospaced))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            .font(.caption)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct DeviceColumn: View {
    var devices: [HIDDeviceSummary]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Devices")
                .font(.headline)
                .padding(.horizontal, 10)
                .padding(.top, 8)

            if devices.isEmpty {
                Text("No ACK05 interfaces")
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                Spacer(minLength: 0)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 6) {
                        ForEach(devices) { device in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(device.displayName)
                                    .lineLimit(1)
                                Text(String(format: "VID 0x%04X PID 0x%04X | usage 0x%04X/0x%04X", device.vendorID, device.productID, device.usagePage, device.usage))
                                    .font(.system(.caption2, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .font(.caption)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
                }
            }
        }
    }
}
