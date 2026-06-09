//
//  MixyCompanionApp.swift
//  MixyCompanion
//

import SwiftUI

@main
struct MixyCompanionApp: App {
    @State private var engine = MashEngine.shared
    @State private var shazam = ShazamService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(engine)
                .environment(shazam)
        }
    }
}
