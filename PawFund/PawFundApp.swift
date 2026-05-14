//
//  PawFundApp.swift
//  PawFund
//
//  Created by ARD on 11/05/26.
//

import SwiftUI

@main
struct PawFundApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var auth = AuthViewModel()

    var body: some Scene {
        WindowGroup {
            Group {
                if auth.isCheckingSession {
                    SplashView()
                } else if auth.isAuthenticated {
                    ContentView()
                } else {
                    AuthView()
                }
            }
            .environmentObject(auth)
            .task { await auth.checkSession() }
            .task(id: auth.isAuthenticated) {
                if auth.isAuthenticated {
                    await NotificationService.requestPermission()
                }
            }
        }
    }
}
