//
//  PawFundApp.swift
//  PawFund
//
//  Created by ARD on 11/05/26.
//

import SwiftUI

@main
struct PawFundApp: App {
    @StateObject private var auth = AuthViewModel()

    var body: some Scene {
        WindowGroup {
            Group {
                if auth.isAuthenticated {
                    ContentView()
                } else {
                    AuthView()
                }
            }
            .environmentObject(auth)
            .task { await auth.checkSession() }
        }
    }
}
