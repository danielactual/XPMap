//
//  ContentView.swift
//  XpMap
//
//  Created by BroadSpectrum on 7/1/26.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        NavigationSplitView {
            ProfileSidebarView()
                .navigationSplitViewColumnWidth(min: 220, ideal: 250)
        } detail: {
            VStack(spacing: 0) {
                HeaderView()
                Divider()
                ScrollView {
                    VStack(spacing: 0) {
                        RemoteLayoutView()
                        Divider()
                        AssignmentDetailView()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minWidth: 500)
                Divider()
                DiagnosticsView()
                    .frame(height: 160)
            }
            .toolbar {
                ToolbarItemGroup {
                    Button {
                        appModel.refreshDevice()
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }

                    Button {
                        appModel.requestAccessibilityPermission()
                    } label: {
                        Label("Accessibility", systemImage: appModel.isAccessibilityTrusted ? "checkmark.shield" : "exclamationmark.shield")
                    }
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppModel.preview)
}
