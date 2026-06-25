//
//  FlockViews.swift
//  GuineaPatrol
//
//  Flock tab: dashboard hub, Flock Setup (01), Yard Photo Markup (02),
//  Flock Detail (15).
//

import SwiftUI

// MARK: - Flock tab hub

struct FlockTab: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        GPScreen {
            ActiveFlockBar()

            // Dashboard stats
            let fid = store.selectedFlockId
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatTile(value: "\(Int(store.coveragePercent(for: fid)))%", label: "Zones patrolled",
                         icon: "map.fill", tint: GP.guinea)
                StatTile(value: "\(Int(store.flockHealth(for: fid)))%", label: "Flock health",
                         icon: "checkmark.seal.fill", tint: GP.clean)
                StatTile(value: "\(store.keetCount(for: fid))", label: "Keets in care",
                         icon: "heart.fill", tint: GP.primary)
                StatTile(value: "\(store.alarmCount(for: fid))", label: "Guard alarms",
                         icon: "bell.fill", tint: GP.action)
            }

            HubSectionTitle(text: "Manage flock")
            NavigationLink(destination: FlockEditor()) {
                HubCard(title: "Flock Setup", subtitle: "Add adults and delicate keets to a new flock",
                        icon: "house.fill", tint: GP.primary)
            }
            NavigationLink(destination: YardMarkupView()) {
                HubCard(title: "Yard Photo Markup", subtitle: "Photo the yard, mark pest zones, nests & roost trees",
                        icon: "photo.on.rectangle", tint: GP.guinea, badge: "\(store.markups.count)")
            }
            if let flock = store.selectedFlock {
                NavigationLink(destination: FlockDetailView(flock: flock)) {
                    HubCard(title: "Flock Detail", subtitle: "Everything about this flock in one card",
                            icon: "checkmark.seal.fill", tint: GP.olive)
                }
            }

            if store.flocks.count > 0 {
                HubSectionTitle(text: "All flocks (\(store.flocks.count))")
                ForEach(store.flocks) { f in
                    NavigationLink(destination: FlockDetailView(flock: f)) {
                        flockRow(f)
                    }
                }
            } else {
                EmptyState(icon: "house.fill", title: "No flock yet",
                           message: "Add your guineas to start patrol, brooding and egg records.")
            }
        }
        .navigationBarTitle("Flock", displayMode: .large)
        .navigationBarItems(
            leading: NavigationLink(destination: SettingsView()) {
                Image(systemName: "gearshape.fill").foregroundColor(GP.primaryActive)
            },
            trailing: NavigationLink(destination: FlockEditor()) {
                Image(systemName: "plus.circle.fill").font(.system(size: 18)).foregroundColor(GP.primaryActive)
            })
    }

    private func flockRow(_ f: Flock) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(f.goal.tint.opacity(0.16)).frame(width: 44, height: 44)
                if let data = f.photo, let ui = UIImage(data: data) {
                    Image(uiImage: ui).resizable().scaledToFill().frame(width: 44, height: 44).clipShape(Circle())
                } else {
                    Image(systemName: f.goal.icon).foregroundColor(f.goal.tint).font(.system(size: 17, weight: .bold))
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(f.name).font(.system(size: 16, weight: .bold)).foregroundColor(GP.textPrimary)
                Text(f.goal.rawValue).font(.system(size: 12)).foregroundColor(GP.textMuted)
            }
            Spacer()
            StatusPill(text: f.status.rawValue, color: f.status.color)
            Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(GP.textMuted)
        }
        .padding(14).background(GP.card).cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(GP.cardBorder, lineWidth: 1))
    }
}

// MARK: - 01 Flock Setup / editor

struct FlockEditor: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings
    @Environment(\.presentationMode) var presentationMode
    var editing: Flock? = nil

    @State private var name = ""
    @State private var goal: FlockGoal = .tickControl
    @State private var freq: UseFrequency = .daily
    @State private var status: FlockStatus = .active
    @State private var adults: Double = 0
    @State private var keets: Double = 0
    @State private var age: Double = 0
    @State private var notes = ""
    @State private var photo: Data? = nil
    @State private var showToast = false
    @State private var toastText = "Flock saved"

    private var canSave: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        GPScreen {
            ScreenIntro(title: editing == nil ? "Add the flock and the keets" : "Update this flock",
                        subtitle: "Set the flock composition — adults and young keets.",
                        icon: "house.fill")

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    GPTextField(title: "Flock name", placeholder: "e.g. Backyard Patrol", text: $name, icon: "tag.fill")
                    SectionLabel("Goal")
                    ChipSelector(options: FlockGoal.allCases, selection: $goal, label: { $0.rawValue }, icon: { $0.icon })
                    SectionLabel("Use frequency")
                    ChipSelector(options: UseFrequency.allCases, selection: $freq, label: { $0.rawValue }, tint: GP.guinea)
                    SectionLabel("Status")
                    ChipSelector(options: FlockStatus.allCases, selection: $status, label: { $0.rawValue }, tint: GP.olive)
                }
            }

            GPCard {
                VStack(spacing: 16) {
                    GPStepperRow(title: "Adults", value: intBinding($adults), range: 0...500, icon: "pawprint.fill")
                    Divider().background(GP.divider)
                    GPStepperRow(title: "Keets", value: intBinding($keets), range: 0...500, icon: "heart.fill")
                    Divider().background(GP.divider)
                    GPSliderRow(title: "Age", value: $age, range: 0...104, step: 1, unit: "wks", tint: GP.guinea)
                }
            }

            PhotoWell(title: "Flock photo (optional)", data: $photo)
            GPNotesField(title: "Notes", text: $notes)

            VStack(spacing: 10) {
                GPButton(title: editing == nil ? "Lock Flock" : "Update Flock",
                         icon: "lock.fill", kind: .primary) { save(pop: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Flock", icon: "checkmark", kind: .clean) { save(pop: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                NavigationLink(destination: PatrolZonesView()) {
                    GPButton(title: "Open Patrol Zones", icon: "map.fill", kind: .ghost, action: {})
                        .allowsHitTesting(false)
                }
            }
        }
        .navigationBarTitle("Flock Setup", displayMode: .inline)
        .onAppear(perform: load)
        .gpToast($showToast, toastText)
    }

    private func intBinding(_ d: Binding<Double>) -> Binding<Int> {
        Binding(get: { Int(d.wrappedValue) }, set: { d.wrappedValue = Double($0) })
    }

    private func load() {
        guard let f = editing else { return }
        name = f.name; goal = f.goal; freq = f.frequency; status = f.status
        adults = Double(f.adults); keets = Double(f.keets); age = Double(f.ageWeeks)
        notes = f.notes; photo = f.photo
    }

    private func save(pop: Bool) {
        guard canSave else { toastText = "Enter a flock name"; withAnimation { showToast = true }; return }
        settings.haptic(.medium)
        if var f = editing {
            f.name = name; f.goal = goal; f.frequency = freq; f.status = status
            f.adults = Int(adults); f.keets = Int(keets); f.ageWeeks = Int(age)
            f.notes = notes; f.photo = photo
            store.updateFlock(f)
            toastText = "Flock updated"
        } else {
            let f = Flock(name: name, goal: goal, frequency: freq, adults: Int(adults),
                          keets: Int(keets), ageWeeks: Int(age), notes: notes, status: status, photo: photo)
            store.addFlock(f)
            store.select(f)
            toastText = "Flock saved"
        }
        withAnimation { showToast = true }
        if pop { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { presentationMode.wrappedValue.dismiss() } }
    }

    private func clear() {
        name = ""; goal = .tickControl; freq = .daily; status = .active
        adults = 0; keets = 0; age = 0; notes = ""; photo = nil
        settings.haptic()
    }
}

// MARK: - 02 Yard Photo Markup

struct YardMarkupView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var caption = ""
    @State private var markType = "Pest zone"
    @State private var severity: Double = 3
    @State private var photo: Data? = nil
    @State private var showToast = false

    private let types = ["Pest zone", "Hidden nest", "Roost tree", "Dust bath"]

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Photo the yard and mark pest zones",
                        subtitle: "Mark pest areas, hidden grass nests and roosting trees.",
                        icon: "photo.on.rectangle", tint: GP.guinea)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    PhotoWell(title: "Yard photo", data: $photo)
                    SectionLabel("Mark area")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 9) {
                            ForEach(types, id: \.self) { t in
                                let on = markType == t
                                Button(action: { withAnimation { markType = t } }) {
                                    Text(t).font(.system(size: 14, weight: .bold))
                                        .foregroundColor(on ? GP.onPrimary : GP.textSecondary)
                                        .padding(.horizontal, 14).padding(.vertical, 10)
                                        .background(on ? GP.guinea : GP.bg2).cornerRadius(11)
                                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(on ? Color.clear : GP.cardBorder, lineWidth: 1))
                                }.buttonStyle(PressableStyle())
                            }
                        }
                    }
                    GPSliderRow(title: "Severity", value: $severity, range: 1...5, step: 1, tint: GP.danger)
                    GPTextField(title: "Caption", placeholder: "e.g. Tick patch by compost", text: $caption, icon: "text.alignleft")
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Pin Markup", icon: "mappin.circle.fill", kind: .primary) { save(clearAfter: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Markup", icon: "checkmark", kind: .clean) { save(clearAfter: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                NavigationLink(destination: PatrolZonesView()) {
                    GPButton(title: "Open Patrol Zones", icon: "map.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                }
            }

            let mine = store.markups.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
            if !mine.isEmpty {
                HubSectionTitle(text: "Markups (\(mine.count))")
                ForEach(mine.sorted { $0.date > $1.date }) { m in
                    markupRow(m)
                }
            }
        }
        .navigationBarTitle("Yard Markup", displayMode: .inline)
        .gpToast($showToast, "Markup pinned")
    }

    private func markupRow(_ m: YardMarkup) -> some View {
        HStack(spacing: 12) {
            if let data = m.photo, let ui = UIImage(data: data) {
                Image(uiImage: ui).resizable().scaledToFill().frame(width: 50, height: 50).clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(GP.bg3).frame(width: 50, height: 50)
                    Image(systemName: "mappin").foregroundColor(GP.guinea)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(m.caption.isEmpty ? m.markType : m.caption).font(.system(size: 15, weight: .bold)).foregroundColor(GP.textPrimary).lineLimit(1)
                HStack(spacing: 8) {
                    Text(m.markType).font(.system(size: 11, weight: .semibold)).foregroundColor(GP.guinea)
                    RatingDots(value: m.severity, tint: GP.danger)
                }
            }
            Spacer()
            Button(action: { store.markups.removeAll { $0.id == m.id }; store.persist(); settings.haptic() }) {
                Image(systemName: "trash").foregroundColor(GP.danger)
            }
        }
        .padding(12).background(GP.card).cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
    }

    private func save(clearAfter: Bool) {
        settings.haptic(.medium)
        let m = YardMarkup(flockId: store.selectedFlockId, caption: caption,
                           markType: markType, severity: Int(severity), photo: photo)
        store.markups.append(m); store.persist()
        withAnimation { showToast = true }
        if clearAfter { clear() }
    }
    private func clear() { caption = ""; markType = "Pest zone"; severity = 3; photo = nil }
}

// MARK: - 15 Flock Detail

struct FlockDetailView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings
    let flock: Flock
    @State private var showToast = false
    @State private var toastText = ""

    private var live: Flock { store.flocks.first { $0.id == flock.id } ?? flock }

    var body: some View {
        GPScreen {
            GPCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle().fill(live.goal.tint.opacity(0.16)).frame(width: 60, height: 60)
                            if let data = live.photo, let ui = UIImage(data: data) {
                                Image(uiImage: ui).resizable().scaledToFill().frame(width: 60, height: 60).clipShape(Circle())
                            } else {
                                Image(systemName: live.goal.icon).font(.system(size: 24, weight: .bold)).foregroundColor(live.goal.tint)
                            }
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(live.name).font(.system(size: 22, weight: .heavy)).foregroundColor(GP.textPrimary)
                            Text(live.goal.rawValue).font(.system(size: 13)).foregroundColor(GP.textSecondary)
                        }
                        Spacer()
                        StatusPill(text: live.status.rawValue, color: live.status.color)
                    }
                    Divider().background(GP.divider)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        detailItem("Adults", "\(live.adults)", "pawprint.fill", GP.guinea)
                        detailItem("Keets", "\(live.keets)", "heart.fill", GP.primary)
                        detailItem("Age", "\(live.ageWeeks) wks", "calendar", GP.olive)
                        detailItem("Zones covered", "\(Int(store.coveragePercent(for: live.id)))%", "map.fill", GP.clean)
                    }
                    if !live.notes.isEmpty {
                        Text(live.notes).font(.system(size: 13)).foregroundColor(GP.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            // related record counts
            GPCard {
                VStack(spacing: 12) {
                    summaryRow("Patrol coverage logs", store.coverage.filter { $0.flockId == live.id }.count, "map.fill", GP.guinea)
                    summaryRow("Brooding records", store.brooding.filter { $0.flockId == live.id }.count, "thermometer", GP.primary)
                    summaryRow("Guard alarms", store.alarms.filter { $0.flockId == live.id }.count, "bell.fill", GP.action)
                    summaryRow("Eggs collected", store.eggsCollected(for: live.id), "fork.knife", GP.clean)
                }
            }

            VStack(spacing: 10) {
                NavigationLink(destination: FlockEditor(editing: live)) {
                    GPButton(title: "Update Flock", icon: "square.and.pencil", kind: .primary, action: {}).allowsHitTesting(false)
                }
                HStack(spacing: 10) {
                    GPButton(title: "Duplicate", icon: "plus.square.on.square", kind: .secondary) { duplicate() }
                    NavigationLink(destination: YardMarkupView()) {
                        GPButton(title: "Open Markup", icon: "photo.on.rectangle", kind: .secondary, action: {}).allowsHitTesting(false)
                    }
                }
                NavigationLink(destination: ReportsExportView()) {
                    GPButton(title: "Open Reports", icon: "doc.text.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                }
                GPButton(title: "Delete Flock", icon: "trash", kind: .danger) { deleteFlock() }
            }
        }
        .navigationBarTitle("Flock Detail", displayMode: .inline)
        .gpToast($showToast, toastText)
    }

    private func detailItem(_ label: String, _ value: String, _ icon: String, _ tint: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(tint).frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(value).font(.system(size: 16, weight: .heavy)).foregroundColor(GP.textPrimary)
                Text(label).font(.system(size: 11)).foregroundColor(GP.textMuted)
            }
            Spacer()
        }
        .padding(10).background(GP.bg2).cornerRadius(12)
    }

    private func summaryRow(_ label: String, _ count: Int, _ icon: String, _ tint: Color) -> some View {
        HStack {
            Image(systemName: icon).foregroundColor(tint).frame(width: 24)
            Text(label).font(.system(size: 14, weight: .semibold)).foregroundColor(GP.textPrimary)
            Spacer()
            Text("\(count)").font(.system(size: 16, weight: .heavy)).foregroundColor(tint)
        }
    }

    private func duplicate() {
        var copy = live
        copy.id = UUID()
        copy.name = live.name + " copy"
        copy.createdAt = Date()
        store.addFlock(copy)
        toastText = "Flock duplicated"; withAnimation { showToast = true }
        settings.haptic(.medium)
    }

    private func deleteFlock() {
        store.deleteFlock(live)
        settings.haptic(.heavy)
    }
}
