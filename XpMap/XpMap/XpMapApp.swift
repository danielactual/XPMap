//
//  XpMapApp.swift
//  XpMap
//
//  Created by BroadSpectrum on 7/1/26.
//

import SwiftUI

@main
struct XpMapApp: App {
    @StateObject private var appModel = AppModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appModel)
                .frame(minWidth: 780, minHeight: 680)
        }
        .commands {
            CommandGroup(replacing: .newItem) { }
        }
    }
}
