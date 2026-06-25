//
//  SettingsView.swift
//  GuineaPatrol
//
//  Every control is wired: theme (live preferredColorScheme), units & currency
//  (reflected app-wide), notifications (real schedule/cancel), haptics, default
//  reminder hour, data export / reset, replay onboarding.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var notifications: NotificationManager
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = true

    @State private var reminderHourD: Double = 18
    @State private var shareItem: ShareItem? = nil
    @State private var showResetAlert = false
    @State private var showToast = false
    @State private var toastText = ""

    var body: some View {
        GPScreen {
            // Appearance
            settingsCard("Appearance", "paintbrush.fill", GP.primary) {
                VStack(alignment: .leading, spacing: 12) {
                    FieldLabel("Theme")
                    HStack(spacing: 10) {
                        ForEach(ThemeMode.allCases) { mode in
                            themeButton(mode)
                        }
                    }
                    Text("Switches the whole app between light, dark and the system setting instantly.")
                        .font(.system(size: 12)).foregroundColor(GP.textMuted)
                }
            }

            // Units & currency
            settingsCard("Units & Currency", "ruler.fill", GP.guinea) {
                VStack(alignment: .leading, spacing: 14) {
                    FieldLabel("Measurement units")
                    ChipSelector(options: MeasureUnit.allCases, selection: $settings.units,
                                 label: { $0.label }, tint: GP.guinea)
                    Divider().background(GP.divider)
                    FieldLabel("Currency")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 9) {
                            ForEach(AppSettings.currencyOptions, id: \.self) { c in
                                let on = settings.currencyCode == c
                                Button(action: { settings.currencyCode = c; settings.haptic() }) {
                                    Text("\(c) \(AppSettings.currencySymbols[c] ?? "")")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(on ? GP.onPrimary : GP.textSecondary)
                                        .padding(.horizontal, 13).padding(.vertical, 9)
                                        .background(on ? GP.primary : GP.bg2).cornerRadius(11)
                                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(on ? Color.clear : GP.cardBorder, lineWidth: 1))
                                }.buttonStyle(PressableStyle())
                            }
                        }
                    }
                    Text("Zones use \(settings.units.area); cost & benefit use \(settings.currencySymbol).")
                        .font(.system(size: 12)).foregroundColor(GP.textMuted)
                }
            }

            // Notifications
            settingsCard("Reminders & Notifications", "bell.badge.fill", GP.action) {
                VStack(alignment: .leading, spacing: 14) {
                    GPToggleRow(title: "Enable reminders", subtitle: notifications.authorized ? "Notifications allowed" : "Tap to allow when adding",
                                icon: "bell.fill", isOn: Binding(
                                    get: { settings.notificationsEnabled },
                                    set: { newVal in
                                        settings.notificationsEnabled = newVal
                                        if newVal {
                                            notifications.requestAuthorization { _ in
                                                notifications.rescheduleAll(store.reminders)
                                            }
                                        } else {
                                            notifications.cancelAll()
                                        }
                                    }), tint: GP.action)
                    Divider().background(GP.divider)
                    GPSliderRow(title: "Default reminder hour", value: $reminderHourD, range: 5...22, step: 1, unit: ":00", tint: GP.primary)
                        .onChange(of: reminderHourD) { v in settings.reminderHour = Int(v) }
                    Text("Used as the default time when you add a new reminder. You have \(store.reminders.count) scheduled.")
                        .font(.system(size: 12)).foregroundColor(GP.textMuted)
                }
            }

            // Haptics
            settingsCard("Feedback", "hand.tap.fill", GP.olive) {
                GPToggleRow(title: "Haptic feedback", subtitle: "Vibrations on actions",
                            icon: "hand.tap.fill", isOn: $settings.hapticsEnabled, tint: GP.olive)
            }

            // Data
            settingsCard("Data", "externaldrive.fill", GP.clean) {
                VStack(spacing: 10) {
                    dataStatRow()
                    GPButton(title: "Export Data (JSON)", icon: "square.and.arrow.up", kind: .secondary) { exportData() }
                    GPButton(title: "Replay Onboarding", icon: "arrow.counterclockwise", kind: .secondary) {
                        settings.haptic(); withAnimation { hasCompletedOnboarding = false }
                    }
                    GPButton(title: "Reset All Data", icon: "trash", kind: .danger) { showResetAlert = true }
                }
            }

            // About / disclaimer
            settingsCard("About", "info.circle.fill", GP.guinea) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack { Text("Guinea Patrol").font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary); Spacer(); Text("v1.0").foregroundColor(GP.textMuted).font(.system(size: 13)) }
                    Text("Private by design — every record, photo and PDF stays on this device. No account, no sign-up, no tracking.")
                        .font(.system(size: 12)).foregroundColor(GP.textSecondary)
                    Text("Estimates only. Keep keets warm and dry, secure the flock at night, and handle birds with care.")
                        .font(.system(size: 12)).foregroundColor(GP.textMuted)
                }
            }
        }
        .navigationBarTitle("Settings", displayMode: .inline)
        .onAppear { reminderHourD = Double(settings.reminderHour) }
        .sheet(item: $shareItem) { item in ActivityView(items: item.items) }
        .alert(isPresented: $showResetAlert) {
            Alert(title: Text("Reset all data?"),
                  message: Text("This permanently deletes every flock, zone and record on this device."),
                  primaryButton: .destructive(Text("Reset")) { resetData() },
                  secondaryButton: .cancel())
        }
        .gpToast($showToast, toastText)
    }

    // MARK: subviews

    private func settingsCard<Content: View>(_ title: String, _ icon: String, _ tint: Color, @ViewBuilder content: () -> Content) -> some View {
        GPCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    ZStack { RoundedRectangle(cornerRadius: 10).fill(tint.opacity(0.16)).frame(width: 34, height: 34)
                        Image(systemName: icon).font(.system(size: 15, weight: .bold)).foregroundColor(tint) }
                    Text(title).font(.system(size: 16, weight: .heavy)).foregroundColor(GP.textPrimary)
                    Spacer()
                }
                content()
            }
        }
    }

    private func themeButton(_ mode: ThemeMode) -> some View {
        let on = settings.themeMode == mode
        return Button(action: { withAnimation { settings.themeMode = mode }; settings.haptic() }) {
            VStack(spacing: 8) {
                Image(systemName: mode.icon).font(.system(size: 20, weight: .bold))
                    .foregroundColor(on ? GP.onPrimary : GP.textSecondary)
                Text(mode.label).font(.system(size: 12, weight: .bold))
                    .foregroundColor(on ? GP.onPrimary : GP.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(on ? GP.primary : GP.bg2)
            .cornerRadius(13)
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(on ? Color.clear : GP.cardBorder, lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
    }

    private func dataStatRow() -> some View {
        HStack(spacing: 14) {
            dataStat("\(store.flocks.count)", "Flocks")
            dataStat("\(store.zones.count)", "Zones")
            dataStat("\(store.coverage.count + store.brooding.count + store.alarms.count + store.eggs.count)", "Records")
        }
    }
    private func dataStat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 20, weight: .heavy)).foregroundColor(GP.primary)
            Text(label).font(.system(size: 11)).foregroundColor(GP.textMuted)
        }.frame(maxWidth: .infinity)
    }

    private func exportData() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = dir.appendingPathComponent("guineapatrol_store.json")
        if FileManager.default.fileExists(atPath: url.path) {
            shareItem = ShareItem(items: [url])
        } else {
            store.persist()
            shareItem = ShareItem(items: [url])
        }
        settings.haptic()
    }

    private func resetData() {
        store.flocks = []; store.zones = []; store.coverage = []; store.markups = []
        store.routines = []; store.alarms = []; store.brooding = []; store.health = []
        store.chickenMix = []; store.forage = []; store.coop = []; store.eggs = []
        store.costs = []; store.predators = []; store.signoffs = []
        for r in store.reminders { notifications.cancel(r) }
        store.reminders = []
        store.selectedFlockId = nil
        store.persist()
        settings.haptic(.heavy)
        toastText = "All data reset"; withAnimation { showToast = true }
    }
}
