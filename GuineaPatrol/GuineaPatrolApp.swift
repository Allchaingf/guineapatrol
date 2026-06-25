//
//  GuineaPatrolApp.swift
//  GuineaPatrol
//
//  Entry point. Flow:  Splash  →  (first launch) Onboarding  →  Main App.
//  No login / welcome / account screens — local & anonymous only.
//

import SwiftUI

@main
struct GuineaPatrolApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var store = DataStore()
    @StateObject private var notifications = NotificationManager.shared

    init() { AppearanceConfigurator.apply() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(store)
                .environmentObject(notifications)
                .preferredColorScheme(settings.themeMode.scheme)
                .accentColor(GP.primary)
        }
    }
}

// MARK: - Root flow coordinator

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showSplash = true
    @EnvironmentObject var notifications: NotificationManager

    var body: some View {
        ZStack {
            if showSplash {
                LaunchView { withAnimation(.easeInOut(duration: 0.55)) { showSplash = false } }
                    .transition(.opacity)
            } else if !hasCompletedOnboarding {
                OnboardingFlow()
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
        .onAppear { notifications.refreshAuthorization() }
    }
}

// MARK: - UIKit appearance (tab + nav bars styled to theme, adaptive)

enum AppearanceConfigurator {
    static func apply() {
        // Navigation bar
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor { tc in
            tc.userInterfaceStyle == .dark ? UIColor(hexString: "#1B1610") : UIColor(hexString: "#FAF4E8")
        }
        let titleColor = UIColor { tc in
            tc.userInterfaceStyle == .dark ? UIColor(hexString: "#F4EAD6") : UIColor(hexString: "#3A2E12")
        }
        nav.titleTextAttributes = [.foregroundColor: titleColor]
        nav.largeTitleTextAttributes = [.foregroundColor: titleColor]
        nav.shadowColor = .clear
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor(hexString: "#BB7F1F")

        // Tab bar
        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = UIColor { tc in
            tc.userInterfaceStyle == .dark ? UIColor(hexString: "#1F1A12") : UIColor(hexString: "#FFFFFF")
        }
        UITabBar.appearance().standardAppearance = tab
        if #available(iOS 15.0, *) {
            UITabBar.appearance().scrollEdgeAppearance = tab
        }
        UITabBar.appearance().tintColor = UIColor(hexString: "#D99A36")
        UITabBar.appearance().unselectedItemTintColor = UIColor(hexString: "#A89464")
    }
}
