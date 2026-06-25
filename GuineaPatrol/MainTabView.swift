//
//  MainTabView.swift
//  GuineaPatrol
//
//  Five-tab shell: Flock • Patrol • Keets • Forage • Reports.
//  Plus shared helpers used across every screen (toast + active-flock bar).
//

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var store: DataStore
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            NavigationView { FlockTab() }.navigationViewStyle(StackNavigationViewStyle())
                .tabItem { Label("Flock", systemImage: "house.fill") }.tag(0)

            NavigationView { PatrolTab() }.navigationViewStyle(StackNavigationViewStyle())
                .tabItem { Label("Patrol", systemImage: "map.fill") }.tag(1)

            NavigationView { KeetsTab() }.navigationViewStyle(StackNavigationViewStyle())
                .tabItem { Label("Keets", systemImage: "thermometer") }.tag(2)

            NavigationView { ForageTab() }.navigationViewStyle(StackNavigationViewStyle())
                .tabItem { Label("Forage", systemImage: "leaf.fill") }.tag(3)

            NavigationView { ReportsTab() }.navigationViewStyle(StackNavigationViewStyle())
                .tabItem { Label("Reports", systemImage: "doc.text.fill") }.tag(4)
        }
    }
}

// MARK: - Toast modifier

extension View {
    func gpToast(_ show: Binding<Bool>, _ text: String) -> some View {
        ZStack {
            self
            if show.wrappedValue {
                VStack {
                    Spacer()
                    SavedToast(text: text).padding(.bottom, 28)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                        withAnimation { show.wrappedValue = false }
                    }
                }
            }
        }
    }
}

// MARK: - Active-flock selector bar (shared by tabs)

struct ActiveFlockBar: View {
    @EnvironmentObject var store: DataStore

    var body: some View {
        if let flock = store.selectedFlock {
            Menu {
                ForEach(store.flocks) { f in
                    Button(action: { store.select(f) }) {
                        Label(f.name, systemImage: f.id == flock.id ? "checkmark" : f.goal.icon)
                    }
                }
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(flock.goal.tint.opacity(0.18)).frame(width: 42, height: 42)
                        if let data = flock.photo, let ui = UIImage(data: data) {
                            Image(uiImage: ui).resizable().scaledToFill().frame(width: 42, height: 42).clipShape(Circle())
                        } else {
                            Image(systemName: flock.goal.icon).font(.system(size: 18, weight: .bold)).foregroundColor(flock.goal.tint)
                        }
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(flock.name).font(.system(size: 16, weight: .heavy)).foregroundColor(GP.textPrimary)
                        Text("\(flock.adults) adults · \(flock.keets) keets").font(.system(size: 12)).foregroundColor(GP.textSecondary)
                    }
                    Spacer()
                    StatusPill(text: flock.status.rawValue, color: flock.status.color)
                    if store.flocks.count > 1 {
                        Image(systemName: "chevron.up.chevron.down").font(.system(size: 12, weight: .bold)).foregroundColor(GP.textMuted)
                    }
                }
                .padding(14).background(GP.card).cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(GP.cardBorder, lineWidth: 1))
            }
        } else {
            NavigationLink(destination: FlockEditor()) {
                HStack(spacing: 12) {
                    Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundColor(GP.primary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Add your first flock").font(.system(size: 16, weight: .heavy)).foregroundColor(GP.textPrimary)
                        Text("Set adults, keets and goal to begin").font(.system(size: 12)).foregroundColor(GP.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundColor(GP.textMuted)
                }
                .padding(14).background(GP.card).cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(GP.primary.opacity(0.4), lineWidth: 1.5))
            }
        }
    }
}

// MARK: - Section title used inside hubs

struct HubSectionTitle: View {
    let text: String
    var body: some View {
        Text(text).font(.system(size: 13, weight: .heavy)).tracking(0.6)
            .foregroundColor(GP.textSecondary)
            .padding(.top, 4)
    }
}
