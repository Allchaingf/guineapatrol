//
//  KeetsViews.swift
//  GuineaPatrol
//
//  Keets tab: hub + Keet Brooding (07), Chicken Integration (12),
//  Health Watch (13).
//

import SwiftUI

// MARK: - Keets tab hub

struct KeetsTab: View {
    @EnvironmentObject var store: DataStore

    var body: some View {
        GPScreen {
            ActiveFlockBar()

            GPCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionLabel("Keet care", icon: "heart.fill")
                    HStack(spacing: 14) {
                        ZStack {
                            Circle().fill(GP.primary.opacity(0.14)).frame(width: 64, height: 64)
                            Image(systemName: "thermometer").font(.system(size: 26, weight: .bold)).foregroundColor(GP.primary)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(store.keetCount(for: store.selectedFlockId)) keets in care")
                                .font(.system(size: 18, weight: .heavy)).foregroundColor(GP.textPrimary)
                            Text("Keets are fragile: keep them warm, dry, on high-protein feed and away from deep water.")
                                .font(.system(size: 12)).foregroundColor(GP.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            HubSectionTitle(text: "Keet tools")
            NavigationLink(destination: KeetBroodingView()) {
                HubCard(title: "Keet Brooding", subtitle: "Warmth, dryness, high-protein feed & safe water",
                        icon: "thermometer", tint: GP.primary, badge: "\(store.brooding.count)", hot: true)
            }
            NavigationLink(destination: HealthWatchView()) {
                HubCard(title: "Health Watch", subtitle: "Condition, parasites and injuries",
                        icon: "cross.case.fill", tint: GP.clean, badge: "\(store.health.count)")
            }
            NavigationLink(destination: ChickenIntegrationView()) {
                HubCard(title: "Chicken Integration", subtitle: "Mixing with hens — bullying & separation",
                        icon: "pawprint.fill", tint: GP.guinea)
            }

            // most recent brooding snapshot
            if let last = store.brooding.filter({ store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }).sorted(by: { $0.date > $1.date }).first {
                let age = store.selectedFlock?.ageWeeks ?? 0
                let st = last.tempStatus(weekAge: age)
                GPCard {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionLabel("Latest brooder", icon: "flame.fill")
                        HStack {
                            Text("\(Int(last.brooderTemp))°C").font(.system(size: 28, weight: .heavy)).foregroundColor(st.1)
                            Spacer()
                            StatusPill(text: st.0, color: st.1)
                        }
                        HStack(spacing: 16) {
                            careFlag("Protein", last.highProtein)
                            careFlag("Dry", last.dry)
                            careFlag("Safe water", last.waterSafe)
                        }
                    }
                }
            }
        }
        .navigationBarTitle("Keets", displayMode: .large)
    }

    private func careFlag(_ label: String, _ ok: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(ok ? GP.clean : GP.danger).font(.system(size: 13))
            Text(label).font(.system(size: 12, weight: .semibold)).foregroundColor(GP.textSecondary)
        }
    }
}

// MARK: - 07 Keet Brooding

struct KeetBroodingView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var keets: Double = 0
    @State private var temp: Double = 35
    @State private var protein = true
    @State private var dry = true
    @State private var safeWater = true
    @State private var note = ""
    @State private var showToast = false

    private var age: Int { store.selectedFlock?.ageWeeks ?? 0 }

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Raise delicate keets safely",
                        subtitle: "Keets chill, damp or in deep water die fast — keep it warm and dry.",
                        icon: "thermometer", tint: GP.primary)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    GPStepperRow(title: "Keets", value: Binding(get: { Int(keets) }, set: { keets = Double($0) }),
                                 range: 0...500, icon: "heart.fill")
                    GPSliderRow(title: "Brooder temp", value: $temp, range: 18...38, step: 1, unit: "°C", tint: GP.action)

                    let st = BroodingRecord(brooderTemp: temp).tempStatus(weekAge: age)
                    HStack {
                        Image(systemName: "flame.fill").foregroundColor(st.1)
                        Text(st.0).font(.system(size: 13, weight: .bold)).foregroundColor(st.1)
                        Spacer()
                        Text("Week \(age)").font(.system(size: 12, weight: .semibold)).foregroundColor(GP.textMuted)
                    }
                    .padding(10).background(st.1.opacity(0.12)).cornerRadius(10)

                    GPToggleRow(title: "High-protein feed", subtitle: "Keets need ~24–28% protein starter",
                                icon: "fork.knife", isOn: $protein, tint: GP.clean)
                    GPToggleRow(title: "Dry bedding", subtitle: "Damp kills keets — keep litter dry",
                                icon: "sun.max.fill", isOn: $dry, tint: GP.clean)
                    GPToggleRow(title: "Safe shallow water", subtitle: "Use marbles/pebbles — keets drown easily",
                                icon: "drop.fill", isOn: $safeWater, tint: GP.clean)
                    GPNotesField(title: "Notes", text: $note)
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Save Brooding", icon: "checkmark.circle.fill", kind: .primary) { save(clearAfter: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Brooding", icon: "checkmark", kind: .clean) { save(clearAfter: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                NavigationLink(destination: PredatorAlarmView()) {
                    GPButton(title: "Open Predator Alarm", icon: "exclamationmark.triangle.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                }
            }

            let mine = store.brooding.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
            if !mine.isEmpty {
                HubSectionTitle(text: "Brooding records (\(mine.count))")
                ForEach(mine.sorted { $0.date > $1.date }) { b in broodRow(b) }
            }
        }
        .navigationBarTitle("Keet Brooding", displayMode: .inline)
        .onAppear { if keets == 0 { keets = Double(store.selectedFlock?.keets ?? 0) } }
        .gpToast($showToast, "Brooding saved")
    }

    private func broodRow(_ b: BroodingRecord) -> some View {
        let st = b.tempStatus(weekAge: age)
        return HStack(spacing: 12) {
            ZStack { Circle().fill(st.1.opacity(0.16)).frame(width: 42, height: 42)
                Text("\(Int(b.brooderTemp))°").font(.system(size: 14, weight: .heavy)).foregroundColor(st.1) }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(b.keets) keets · \(b.date.dayMonth)").font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary)
                HStack(spacing: 8) {
                    miniFlag(b.highProtein, "fork.knife"); miniFlag(b.dry, "sun.max.fill"); miniFlag(b.waterSafe, "drop.fill")
                }
            }
            Spacer()
            Button(action: { store.brooding.removeAll { $0.id == b.id }; store.persist() }) {
                Image(systemName: "trash").foregroundColor(GP.danger)
            }
        }
        .padding(12).background(GP.card).cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
    }
    private func miniFlag(_ ok: Bool, _ icon: String) -> some View {
        Image(systemName: icon).font(.system(size: 11)).foregroundColor(ok ? GP.clean : GP.danger)
    }

    private func save(clearAfter: Bool) {
        let b = BroodingRecord(flockId: store.selectedFlockId, keets: Int(keets), brooderTemp: temp,
                               highProtein: protein, waterSafe: safeWater, dry: dry, note: note)
        store.brooding.append(b); store.persist()
        settings.haptic(.medium)
        withAnimation { showToast = true }
        if clearAfter { clear() }
    }
    private func clear() { temp = 35; protein = true; dry = true; safeWater = true; note = "" }
}

// MARK: - 13 Health Watch

struct HealthWatchView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var condition = "Active & alert"
    @State private var parasites = "None seen"
    @State private var injuries = "None"
    @State private var action = ""
    @State private var showToast = false

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Watch flock health and parasites",
                        subtitle: "Catch parasites and flight/tree injuries early.",
                        icon: "cross.case.fill", tint: GP.clean)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    GPTextField(title: "Condition", placeholder: "e.g. Active & alert", text: $condition, icon: "heart.fill")
                    GPTextField(title: "Parasites", placeholder: "e.g. Lice / mites / none", text: $parasites, icon: "ant.fill")
                    GPTextField(title: "Injuries", placeholder: "e.g. None / wing scrape", text: $injuries, icon: "bandage.fill")
                    GPTextField(title: "Action", placeholder: "e.g. Dust bath, isolate bird", text: $action, icon: "checkmark.shield.fill")
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Save Health", icon: "checkmark.circle.fill", kind: .primary) { save(clearAfter: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Health", icon: "checkmark", kind: .clean) { save(clearAfter: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                if let f = store.selectedFlock {
                    NavigationLink(destination: FlockDetailView(flock: f)) {
                        GPButton(title: "Open Flock Detail", icon: "checkmark.seal.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                    }
                }
            }

            let mine = store.health.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
            if !mine.isEmpty {
                HubSectionTitle(text: "Health records (\(mine.count))")
                ForEach(mine.sorted { $0.date > $1.date }) { h in
                    HStack(spacing: 12) {
                        ZStack { Circle().fill(GP.clean.opacity(0.16)).frame(width: 40, height: 40)
                            Image(systemName: "cross.case.fill").foregroundColor(GP.clean) }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(h.condition).font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary)
                            Text("Parasites: \(h.parasites) · \(h.date.dayMonth)").font(.system(size: 12)).foregroundColor(GP.textMuted).lineLimit(1)
                        }
                        Spacer()
                        Button(action: { store.health.removeAll { $0.id == h.id }; store.persist() }) {
                            Image(systemName: "trash").foregroundColor(GP.danger)
                        }
                    }
                    .padding(12).background(GP.card).cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
                }
            }
        }
        .navigationBarTitle("Health Watch", displayMode: .inline)
        .gpToast($showToast, "Health saved")
    }

    private func save(clearAfter: Bool) {
        let h = HealthRecord(flockId: store.selectedFlockId, condition: condition, parasites: parasites,
                             injuries: injuries, action: action)
        store.health.append(h); store.persist()
        settings.haptic(.medium)
        withAnimation { showToast = true }
        if clearAfter { clear() }
    }
    private func clear() { condition = "Active & alert"; parasites = "None seen"; injuries = "None"; action = "" }
}

// MARK: - 12 Chicken Integration

struct ChickenIntegrationView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var mixed = false
    @State private var bully: Double = 2
    @State private var separated = false
    @State private var notes = ""
    @State private var showToast = false

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Mix with chickens carefully",
                        subtitle: "Guineas can bully hens — watch for it and separate if needed.",
                        icon: "pawprint.fill", tint: GP.guinea)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    GPToggleRow(title: "Mixed with hens?", subtitle: "Sharing space with chickens",
                                icon: "pawprint.fill", isOn: $mixed, tint: GP.guinea)
                    GPSliderRow(title: "Bullying risk", value: $bully, range: 1...5, step: 1, tint: GP.danger)
                    GPToggleRow(title: "Separated groups", subtitle: "Guineas and hens kept apart",
                                icon: "rectangle.split.2x1.fill", isOn: $separated, tint: GP.clean)
                    if mixed && bully >= 4 && !separated {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(GP.danger)
                            Text("High bullying risk while mixed — consider separating the flocks.")
                                .font(.system(size: 12, weight: .semibold)).foregroundColor(GP.danger)
                        }
                        .padding(10).background(GP.danger.opacity(0.12)).cornerRadius(10)
                    }
                    GPNotesField(title: "Notes", text: $notes)
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Save Mix", icon: "checkmark.circle.fill", kind: .primary) { save(clearAfter: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Mix", icon: "checkmark", kind: .clean) { save(clearAfter: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                NavigationLink(destination: HealthWatchView()) {
                    GPButton(title: "Open Health Watch", icon: "cross.case.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                }
            }

            let mine = store.chickenMix.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
            if !mine.isEmpty {
                HubSectionTitle(text: "Integration notes (\(mine.count))")
                ForEach(mine.sorted { $0.date > $1.date }) { c in
                    HStack(spacing: 12) {
                        ZStack { Circle().fill((c.separated ? GP.clean : GP.guinea).opacity(0.16)).frame(width: 40, height: 40)
                            Image(systemName: c.separated ? "rectangle.split.2x1.fill" : "pawprint.fill")
                                .foregroundColor(c.separated ? GP.clean : GP.guinea) }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(c.mixedWithHens ? "Mixed with hens" : "Kept separate").font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary)
                            HStack(spacing: 6) {
                                Text("Bully risk").font(.system(size: 11)).foregroundColor(GP.textMuted)
                                RatingDots(value: c.bullyingRisk, tint: GP.danger)
                            }
                        }
                        Spacer()
                        Button(action: { store.chickenMix.removeAll { $0.id == c.id }; store.persist() }) {
                            Image(systemName: "trash").foregroundColor(GP.danger)
                        }
                    }
                    .padding(12).background(GP.card).cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
                }
            }
        }
        .navigationBarTitle("Chicken Integration", displayMode: .inline)
        .gpToast($showToast, "Saved")
    }

    private func save(clearAfter: Bool) {
        let c = ChickenMixRecord(flockId: store.selectedFlockId, mixedWithHens: mixed,
                                 bullyingRisk: Int(bully), separated: separated, notes: notes)
        store.chickenMix.append(c); store.persist()
        settings.haptic(.medium)
        withAnimation { showToast = true }
        if clearAfter { clear() }
    }
    private func clear() { mixed = false; bully = 2; separated = false; notes = "" }
}
