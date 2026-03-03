//
//  medicine_boxApp.swift
//  medicine box
//
//  Created by IF on 2026/3/2.
//

import SwiftUI
import SwiftData

@main
struct medicine_boxApp: App {
    @State private var storeManager = StoreManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(storeManager)
        }
        .modelContainer(for: Medicine.self)
    }
}
