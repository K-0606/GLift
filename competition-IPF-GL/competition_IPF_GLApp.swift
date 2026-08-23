//
//  competition_IPF_GLApp.swift
//  competition-IPF-GL
//
//  Created by KUN on 2026/8/17.
//

import SwiftUI
import SwiftData

@main
struct competition_IPF_GLApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: Athlete.self)
    }
}
