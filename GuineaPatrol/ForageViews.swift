//
//  ForageViews.swift
//  GuineaPatrol
//
//  Forage tab: hub + Forage & Supplement (09), Coop & Roost (10),
//  Eggs & Season (11), Cost & Benefit (14).
//

import SwiftUI

// MARK: - Forage tab hub

struct ForageTab: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        GPScreen {
            ActiveFlockBar()

            let fid = store.selectedFlockId
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatTile(value: "\(store.eggsCollected(for: fid))", label: "Eggs collected", icon: "fork.knife", tint: GP.primary)
                StatTile(value: "\(settings.currencySymbol)\(Int(store.netBenefit(for: fid)))", label: "Net benefit", icon: "dollarsign.circle.fill", tint: GP.clean)
            }

            HubSectionTitle(text: "Forage & seasonal")
            NavigationLink(destination: ForageSupplementView()) {
                HubCard(title: "Forage & Supplement", subtitle: "Guineas forage most of it — supplement lightly",
                        icon: "leaf.fill", tint: GP.clean, badge: "\(store.forage.count)")
            }
            NavigationLink(destination: CoopRoostView()) {
                HubCard(title: "Coop & Roost", subtitle: "Train them to return and roost inside",
                        icon: "house.fill", tint: GP.primary)
            }
            NavigationLink(destination: EggsSeasonView()) {
                HubCard(title: "Eggs & Season", subtitle: "Find seasonal eggs in hidden grass nests",
                        icon: "fork.knife", tint: GP.olive, badge: "\(store.eggsCollected(for: fid))")
            }
            NavigationLink(destination: CostBenefitView()) {
                HubCard(title: "Cost & Benefit", subtitle: "Weigh pest-control value against feed cost",
                        icon: "dollarsign.circle.fill", tint: GP.guinea)
            }
        }
        .navigationBarTitle("Forage", displayMode: .large)
    }
}

// MARK: - 09 Forage & Supplement

struct ForageSupplementView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var quality: Double = 4
    @State private var feed = "Scratch grain"
    @State private var season: Season = .summer
    @State private var amount: Double = 200
    @State private var showToast = false

    private let feeds = ["Scratch grain", "Layer pellets", "Mealworms", "Greens", "Game feed"]

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Mostly forage, supplement lightly",
                        subtitle: "Evening supplement also trains the flock to come home.",
                        icon: "leaf.fill", tint: GP.clean)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    GPSliderRow(title: "Forage quality", value: $quality, range: 1...5, step: 1, tint: GP.clean)
                    SectionLabel("Supplement feed")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 9) {
                            ForEach(feeds, id: \.self) { f in
                                let on = feed == f
                                Button(action: { withAnimation { feed = f } }) {
                                    Text(f).font(.system(size: 13, weight: .bold))
                                        .foregroundColor(on ? .white : GP.textSecondary)
                                        .padding(.horizontal, 13).padding(.vertical, 9)
                                        .background(on ? GP.clean : GP.bg2).cornerRadius(11)
                                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(on ? Color.clear : GP.cardBorder, lineWidth: 1))
                                }.buttonStyle(PressableStyle())
                            }
                        }
                    }
                    SectionLabel("Season")
                    ChipSelector(options: Season.allCases, selection: $season, label: { $0.rawValue }, icon: { $0.icon }, tint: GP.primary)
                    GPNumberField(title: "Amount per evening", value: $amount, unit: "g")
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Save Forage", icon: "checkmark.circle.fill", kind: .primary) { save(clearAfter: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Forage", icon: "checkmark", kind: .clean) { save(clearAfter: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                NavigationLink(destination: CoopRoostView()) {
                    GPButton(title: "Open Coop & Roost", icon: "house.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                }
            }

            let mine = store.forage.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
            if !mine.isEmpty {
                HubSectionTitle(text: "Forage records (\(mine.count))")
                ForEach(mine.sorted { $0.date > $1.date }) { f in
                    HStack(spacing: 12) {
                        ZStack { Circle().fill(GP.clean.opacity(0.16)).frame(width: 40, height: 40)
                            Image(systemName: f.season.icon).foregroundColor(GP.clean) }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(f.supplementFeed) · \(Int(f.amountGrams))g").font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary)
                            HStack(spacing: 6) {
                                Text("\(f.season.rawValue)").font(.system(size: 11)).foregroundColor(GP.textMuted)
                                RatingDots(value: f.forageQuality, tint: GP.clean)
                            }
                        }
                        Spacer()
                        Button(action: { store.forage.removeAll { $0.id == f.id }; store.persist() }) {
                            Image(systemName: "trash").foregroundColor(GP.danger)
                        }
                    }
                    .padding(12).background(GP.card).cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
                }
            }
        }
        .navigationBarTitle("Forage & Supplement", displayMode: .inline)
        .gpToast($showToast, "Forage saved")
    }

    private func save(clearAfter: Bool) {
        let f = ForageRecord(flockId: store.selectedFlockId, forageQuality: Int(quality),
                             supplementFeed: feed, season: season, amountGrams: amount)
        store.forage.append(f); store.persist()
        settings.haptic(.medium)
        withAnimation { showToast = true }
        if clearAfter { clear() }
    }
    private func clear() { quality = 4; feed = "Scratch grain"; season = .summer; amount = 200 }
}

// MARK: - 10 Coop & Roost

struct CoopRoostView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var height: Double = 1.5
    @State private var training: Double = 3
    @State private var density: Double = 0.25
    @State private var resistance: Double = 3
    @State private var showToast = false

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Train them to return and roost inside",
                        subtitle: "Guineas are stubborn — reward a high indoor roost over trees.",
                        icon: "house.fill", tint: GP.primary)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    GPSliderRow(title: "Roost height", value: $height, range: 0.5...4, step: 0.1, unit: "m", tint: GP.guinea)
                    GPSliderRow(title: "Return training progress", value: $training, range: 1...5, step: 1, tint: GP.clean)
                    GPSliderRow(title: "Coop density", value: $density, range: 0...2, step: 0.05, unit: "/m²", tint: GP.primary)
                    GPSliderRow(title: "Resistance (stubbornness)", value: $resistance, range: 1...5, step: 1, tint: GP.danger)

                    let ok = training >= 4 && resistance <= 2
                    HStack(spacing: 8) {
                        Image(systemName: ok ? "checkmark.seal.fill" : "info.circle.fill").foregroundColor(ok ? GP.clean : GP.warn)
                        Text(ok ? "Flock returns reliably to the coop." : "Keep training with evening feed to beat tree-roosting.")
                            .font(.system(size: 12, weight: .semibold)).foregroundColor(ok ? GP.clean : GP.warn)
                    }
                    .padding(10).background((ok ? GP.clean : GP.warn).opacity(0.12)).cornerRadius(10)
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Save Coop", icon: "checkmark.circle.fill", kind: .primary) { save(clearAfter: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Coop", icon: "checkmark", kind: .clean) { save(clearAfter: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                NavigationLink(destination: EggsSeasonView()) {
                    GPButton(title: "Open Eggs & Season", icon: "fork.knife", kind: .ghost, action: {}).allowsHitTesting(false)
                }
            }

            let mine = store.coop.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
            if !mine.isEmpty {
                HubSectionTitle(text: "Coop records (\(mine.count))")
                ForEach(mine.sorted { $0.date > $1.date }) { c in
                    HStack(spacing: 12) {
                        ZStack { Circle().fill(GP.primary.opacity(0.16)).frame(width: 40, height: 40)
                            Image(systemName: "house.fill").foregroundColor(GP.primary) }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Roost \(String(format: "%.1f", c.roostHeight))m · \(c.date.dayMonth)").font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary)
                            HStack(spacing: 6) {
                                Text("Training").font(.system(size: 11)).foregroundColor(GP.textMuted)
                                RatingDots(value: c.returnTraining, tint: GP.clean)
                            }
                        }
                        Spacer()
                        Button(action: { store.coop.removeAll { $0.id == c.id }; store.persist() }) {
                            Image(systemName: "trash").foregroundColor(GP.danger)
                        }
                    }
                    .padding(12).background(GP.card).cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
                }
            }
        }
        .navigationBarTitle("Coop & Roost", displayMode: .inline)
        .gpToast($showToast, "Coop saved")
    }

    private func save(clearAfter: Bool) {
        let c = CoopRecord(flockId: store.selectedFlockId, roostHeight: height, returnTraining: Int(training),
                           density: density, resistance: Int(resistance))
        store.coop.append(c); store.persist()
        settings.haptic(.medium)
        withAnimation { showToast = true }
        if clearAfter { clear() }
    }
    private func clear() { height = 1.5; training = 3; density = 0.25; resistance = 3 }
}

// MARK: - 11 Eggs & Season

struct EggsSeasonView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var season: Season = .summer
    @State private var nests: Double = 0
    @State private var eggs: Double = 0
    @State private var nestMap = ""
    @State private var showToast = false

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Find seasonal eggs in hidden nests",
                        subtitle: "Guineas hide communal nests in grass — map them so eggs aren't lost.",
                        icon: "fork.knife", tint: GP.olive)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    SectionLabel("Laying season")
                    ChipSelector(options: Season.allCases, selection: $season, label: { $0.rawValue }, icon: { $0.icon }, tint: GP.primary)
                    GPStepperRow(title: "Hidden nests found", value: Binding(get: { Int(nests) }, set: { nests = Double($0) }), range: 0...50, icon: "mappin")
                    GPStepperRow(title: "Eggs collected", value: Binding(get: { Int(eggs) }, set: { eggs = Double($0) }), range: 0...500, icon: "fork.knife")
                    GPTextField(title: "Nest map", placeholder: "e.g. Fern, fence corner, woodpile", text: $nestMap, icon: "map.fill")
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Log Eggs", icon: "checkmark.circle.fill", kind: .primary) { save(clearAfter: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Eggs", icon: "checkmark", kind: .clean) { save(clearAfter: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                NavigationLink(destination: ChickenIntegrationView()) {
                    GPButton(title: "Open Chicken Integration", icon: "pawprint.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                }
            }

            let mine = store.eggs.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
            if !mine.isEmpty {
                GPCard {
                    HStack {
                        EggShape().fill(GP.primaryHi).frame(width: 26, height: 34)
                        Text("\(store.eggsCollected(for: store.selectedFlockId)) eggs this season")
                            .font(.system(size: 16, weight: .heavy)).foregroundColor(GP.textPrimary)
                        Spacer()
                    }
                }
                HubSectionTitle(text: "Egg logs (\(mine.count))")
                ForEach(mine.sorted { $0.date > $1.date }) { e in
                    HStack(spacing: 12) {
                        ZStack { Circle().fill(GP.olive.opacity(0.16)).frame(width: 40, height: 40)
                            EggShape().fill(GP.olive).frame(width: 16, height: 22) }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(e.eggsCollected) eggs · \(e.hiddenNests) nests").font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary)
                            Text("\(e.season.rawValue)\(e.nestMap.isEmpty ? "" : " · \(e.nestMap)")").font(.system(size: 12)).foregroundColor(GP.textMuted).lineLimit(1)
                        }
                        Spacer()
                        Button(action: { store.eggs.removeAll { $0.id == e.id }; store.persist() }) {
                            Image(systemName: "trash").foregroundColor(GP.danger)
                        }
                    }
                    .padding(12).background(GP.card).cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
                }
            }
        }
        .navigationBarTitle("Eggs & Season", displayMode: .inline)
        .gpToast($showToast, "Eggs logged")
    }

    private func save(clearAfter: Bool) {
        let e = EggRecord(flockId: store.selectedFlockId, season: season, hiddenNests: Int(nests),
                          eggsCollected: Int(eggs), nestMap: nestMap)
        store.eggs.append(e); store.persist()
        settings.haptic(.medium)
        withAnimation { showToast = true }
        if clearAfter { clear() }
    }
    private func clear() { nests = 0; eggs = 0; nestMap = "" }
}

// MARK: - 14 Cost & Benefit

struct CostBenefitView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var feedCost: Double = 0
    @State private var reduction: Double = 0
    @State private var value: Double = 0
    @State private var calculated: Double? = nil
    @State private var showToast = false

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Weigh pest control value vs cost",
                        subtitle: "See the real payback of the flock — fewer ticks vs feed spend.",
                        icon: "dollarsign.circle.fill", tint: GP.guinea)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    GPNumberField(title: "Feed cost (\(settings.currencyCode))", value: $feedCost, unit: settings.currencySymbol)
                    GPSliderRow(title: "Pest reduction", value: $reduction, range: 0...100, step: 5, unit: "%", tint: GP.clean)
                    GPNumberField(title: "Egg / meat value (\(settings.currencyCode))", value: $value, unit: settings.currencySymbol)
                }
            }

            if let net = calculated {
                GPCard {
                    VStack(spacing: 8) {
                        Text("Estimated net value").font(.system(size: 13, weight: .semibold)).foregroundColor(GP.textSecondary)
                        Text("\(settings.currencySymbol)\(String(format: "%.0f", net))")
                            .font(.system(size: 38, weight: .heavy)).foregroundColor(net >= 0 ? GP.clean : GP.danger)
                        Text(net >= 0 ? "The flock pays for itself in pest control." : "Currently costing more than its return.")
                            .font(.system(size: 12)).foregroundColor(GP.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Calculate", icon: "equal.circle.fill", kind: .primary) { calc() }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Stats", icon: "checkmark", kind: .clean) { save() }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                if let f = store.selectedFlock {
                    NavigationLink(destination: FlockDetailView(flock: f)) {
                        GPButton(title: "Open Flock Detail", icon: "checkmark.seal.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                    }
                }
            }

            let mine = store.costs.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
            if !mine.isEmpty {
                HubSectionTitle(text: "Cost records (\(mine.count))")
                ForEach(mine.sorted { $0.date > $1.date }) { c in
                    HStack(spacing: 12) {
                        ZStack { Circle().fill((c.netValue() >= 0 ? GP.clean : GP.danger).opacity(0.16)).frame(width: 42, height: 42)
                            Image(systemName: c.netValue() >= 0 ? "arrow.up.right" : "arrow.down.right")
                                .foregroundColor(c.netValue() >= 0 ? GP.clean : GP.danger) }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Net \(settings.currencySymbol)\(String(format: "%.0f", c.netValue()))").font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary)
                            Text("Feed \(settings.currencySymbol)\(Int(c.feedCost)) · \(Int(c.pestReductionPct))% pests").font(.system(size: 12)).foregroundColor(GP.textMuted)
                        }
                        Spacer()
                        Button(action: { store.costs.removeAll { $0.id == c.id }; store.persist() }) {
                            Image(systemName: "trash").foregroundColor(GP.danger)
                        }
                    }
                    .padding(12).background(GP.card).cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
                }
            }
        }
        .navigationBarTitle("Cost & Benefit", displayMode: .inline)
        .gpToast($showToast, "Stats kept")
    }

    private func calc() {
        let rec = CostBenefitRecord(feedCost: feedCost, pestReductionPct: reduction, eggMeatValue: value)
        withAnimation { calculated = rec.netValue() }
        settings.haptic(.medium)
    }
    private func save() {
        let c = CostBenefitRecord(flockId: store.selectedFlockId, feedCost: feedCost,
                                  pestReductionPct: reduction, eggMeatValue: value)
        store.costs.append(c); store.persist()
        calc()
        withAnimation { showToast = true }
    }
    private func clear() { feedCost = 0; reduction = 0; value = 0; calculated = nil }
}
