//
//  ContentView.swift
//  competition-IPF-GL
//
//  Created by KUN on 2026/8/17.
//

import SwiftUI

struct ContentView: View {
    @AppStorage("appTheme") private var appTheme: AppTheme = .system

    var body: some View {
        TabView {
            SingleCalculatorView()
                .tabItem {
                    Label("換算", systemImage: "figure.strengthtraining.traditional")
                }

            RPECalculatorView()
                .tabItem {
                    Label("RPE", systemImage: "gauge.with.dots.needle.67percent")
                }

            ComparisonView()
                .tabItem {
                    Label("榜單", systemImage: "list.number")
                }
        }
        .preferredColorScheme(appTheme.colorScheme)
        .tint(appTheme.overrideTint)
    }
}

#Preview {
    ContentView()
}
