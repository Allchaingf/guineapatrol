//
//  PatrolViews.swift
//  GuineaPatrol
//
//  Patrol tab: hub + Patrol Zones (03), Coverage & Pest Watch (04),
//  Free-range Routine (05), Alarm & Noise (06), Predator Alarm (08).
//

import SwiftUI

func pressureColor(_ p: Int) -> Color {
    switch p {
    case ...2: return GP.clean
    case 3:    return GP.warn
    default:   return GP.danger
    }
}

// MARK: - Patrol tab hub

struct PatrolTab: View {
    @EnvironmentObject var store: DataStore

    var body: some View {
        GPScreen {
            ActiveFlockBar()

            // yard map
            let zones = store.zonesFor(store.selectedFlockId)
            GPCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        SectionLabel("Patrol map", icon: "map.fill")
                        Spacer()
                        Text("\(Int(store.coveragePercent(for: store.selectedFlockId)))% covered")
                            .font(.system(size: 12, weight: .heavy)).foregroundColor(GP.clean)
                    }
                    if zones.isEmpty {
                        Text("No zones yet — add patrol zones to build the yard map.")
                            .font(.system(size: 13)).foregroundColor(GP.textMuted).padding(.vertical, 12)
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(zones) { z in zoneTile(z) }
                        }
                        HStack(spacing: 14) {
                            legend(GP.clean, "Clean"); legend(GP.warn, "Pressure"); legend(GP.danger, "Heavy")
                        }.padding(.top, 4)
                    }
                }
            }

            HubSectionTitle(text: "Patrol tools")
            NavigationLink(destination: PatrolZonesView()) {
                HubCard(title: "Patrol Zones", subtitle: "Divide the yard into zones with pest priority",
                        icon: "square.grid.2x2.fill", tint: GP.guinea, badge: "\(zones.count)", hot: true)
            }
            NavigationLink(destination: CoverageWatchView()) {
                HubCard(title: "Coverage & Pest Watch", subtitle: "Log coverage and tick/bug before vs after",
                        icon: "chart.bar.fill", tint: GP.clean, hot: true)
            }
            NavigationLink(destination: FreeRangeView()) {
                HubCard(title: "Free-range Routine", subtitle: "Manage out & roost times, herd them in",
                        icon: "sun.max.fill", tint: GP.primary)
            }
            NavigationLink(destination: AlarmNoiseView()) {
                HubCard(title: "Alarm & Noise", subtitle: "Log guard alarms and neighbour noise notes",
                        icon: "bell.fill", tint: GP.action, badge: "\(store.alarms.count)")
            }
            NavigationLink(destination: PredatorAlarmView()) {
                HubCard(title: "Predator Alarm", subtitle: "Use the alarm role, secure the flock at night",
                        icon: "exclamationmark.triangle.fill", tint: GP.danger)
            }
        }
        .navigationBarTitle("Patrol", displayMode: .large)
    }

    private func zoneTile(_ z: PatrolZone) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: z.type.icon).font(.system(size: 13, weight: .bold)).foregroundColor(pressureColor(z.pestPressure))
                Spacer()
                if z.patrolled {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 13)).foregroundColor(GP.clean)
                }
            }
            Text(z.name).font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary).lineLimit(1)
            RatingDots(value: z.pestPressure, tint: pressureColor(z.pestPressure))
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(pressureColor(z.pestPressure).opacity(0.10))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(pressureColor(z.pestPressure).opacity(0.4), lineWidth: 1))
    }

    private func legend(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 5) { Circle().fill(c).frame(width: 8, height: 8); Text(t).font(.system(size: 11)).foregroundColor(GP.textMuted) }
    }
}

// MARK: - 03 Patrol Zones

struct PatrolZonesView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var name = ""
    @State private var type: ZoneType = .garden
    @State private var area: Double = 80
    @State private var pressure: Double = 3
    @State private var priority: Priority = .medium
    @State private var order: Double = 1
    @State private var showToast = false

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Divide the yard into patrol zones",
                        subtitle: "Set each zone's pest pressure and priority for the flock.",
                        icon: "square.grid.2x2.fill", tint: GP.guinea)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    GPTextField(title: "Zone name", placeholder: "e.g. Veg Garden", text: $name, icon: "mappin")
                    SectionLabel("Area type")
                    ChipSelector(options: ZoneType.allCases, selection: $type, label: { $0.rawValue }, icon: { $0.icon }, tint: GP.guinea)
                    GPNumberField(title: "Area (\(settings.units.area))", value: $area, unit: settings.units.area)
                    GPSliderRow(title: "Pest pressure", value: $pressure, range: 1...5, step: 1, tint: GP.danger)
                    SectionLabel("Priority")
                    ChipSelector(options: Priority.allCases, selection: $priority, label: { $0.label }, tint: GP.action)
                    GPSliderRow(title: "Coverage order", value: $order, range: 1...12, step: 1, tint: GP.guinea)
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Add Zone", icon: "plus.circle.fill", kind: .primary) { save(clearAfter: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Zones", icon: "checkmark", kind: .clean) { save(clearAfter: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                NavigationLink(destination: CoverageWatchView()) {
                    GPButton(title: "Open Coverage & Pest", icon: "chart.bar.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                }
            }

            let zones = store.zonesFor(store.selectedFlockId)
            if !zones.isEmpty {
                HubSectionTitle(text: "Zones (\(zones.count))")
                ForEach(zones) { z in zoneRow(z) }
            }
        }
        .navigationBarTitle("Patrol Zones", displayMode: .inline)
        .gpToast($showToast, "Zone added")
    }

    private func zoneRow(_ z: PatrolZone) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10).fill(pressureColor(z.pestPressure).opacity(0.16)).frame(width: 44, height: 44)
                Image(systemName: z.type.icon).foregroundColor(pressureColor(z.pestPressure))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(z.name).font(.system(size: 15, weight: .bold)).foregroundColor(GP.textPrimary)
                HStack(spacing: 6) {
                    StatusPill(text: z.priority.label, color: z.priority.color)
                    RatingDots(value: z.pestPressure, tint: pressureColor(z.pestPressure))
                }
            }
            Spacer()
            Button(action: { togglePatrolled(z) }) {
                Image(systemName: z.patrolled ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22)).foregroundColor(z.patrolled ? GP.clean : GP.cardBorder)
            }
            Button(action: { store.zones.removeAll { $0.id == z.id }; store.persist(); settings.haptic() }) {
                Image(systemName: "trash").foregroundColor(GP.danger)
            }
        }
        .padding(12).background(GP.card).cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
    }

    private func togglePatrolled(_ z: PatrolZone) {
        if let i = store.zones.firstIndex(where: { $0.id == z.id }) {
            store.zones[i].patrolled.toggle(); store.persist(); settings.haptic()
        }
    }

    private func save(clearAfter: Bool) {
        let title = name.trimmingCharacters(in: .whitespaces).isEmpty ? type.rawValue : name
        let z = PatrolZone(flockId: store.selectedFlockId, name: title, type: type,
                           areaValue: area, pestPressure: Int(pressure), priority: priority,
                           coverageOrder: Int(order))
        store.zones.append(z); store.persist()
        settings.haptic(.medium)
        withAnimation { showToast = true }
        if clearAfter { clear() }
    }
    private func clear() { name = ""; type = .garden; area = 80; pressure = 3; priority = .medium; order = 1 }
}

// MARK: - 04 Coverage & Pest Watch

struct CoverageWatchView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var zoneName = ""
    @State private var patrolled = true
    @State private var before: Double = 4
    @State private var after: Double = 2
    @State private var showToast = false

    private var zones: [PatrolZone] { store.zonesFor(store.selectedFlockId) }

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Track coverage and pest pressure",
                        subtitle: "Mark which zones got patrolled and the tick/bug change.",
                        icon: "chart.bar.fill", tint: GP.clean)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    SectionLabel("Zone")
                    if zones.isEmpty {
                        GPTextField(title: "Zone name", placeholder: "Type a zone", text: $zoneName, icon: "mappin")
                    } else {
                        Menu {
                            ForEach(zones) { z in Button(z.name) { zoneName = z.name } }
                        } label: {
                            HStack {
                                Image(systemName: "mappin").foregroundColor(GP.guinea)
                                Text(zoneName.isEmpty ? "Choose a zone" : zoneName)
                                    .foregroundColor(zoneName.isEmpty ? GP.textMuted : GP.textPrimary)
                                Spacer()
                                Image(systemName: "chevron.down").foregroundColor(GP.textMuted)
                            }
                            .font(.system(size: 16, weight: .semibold)).gpFieldStyle()
                        }
                    }
                    GPToggleRow(title: "Patrolled?", subtitle: "Mark this zone as covered today",
                                icon: "checkmark.shield.fill", isOn: $patrolled, tint: GP.clean)
                    GPSliderRow(title: "Tick/Bug level — Before", value: $before, range: 0...5, step: 1, tint: GP.danger)
                    GPSliderRow(title: "Tick/Bug level — After", value: $after, range: 0...5, step: 1, tint: GP.clean)

                    let red = max(0, Int(before) - Int(after))
                    HStack {
                        Image(systemName: red > 0 ? "arrow.down.right" : "minus")
                            .foregroundColor(red > 0 ? GP.clean : GP.textMuted)
                        Text(red > 0 ? "Pest pressure down \(red) point\(red == 1 ? "" : "s")" : "No change recorded")
                            .font(.system(size: 13, weight: .bold)).foregroundColor(red > 0 ? GP.clean : GP.textMuted)
                        Spacer()
                    }
                    .padding(10).background(GP.bg2).cornerRadius(10)
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Log Coverage", icon: "checkmark.circle.fill", kind: .primary) { save(clearAfter: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Watch", icon: "checkmark", kind: .clean) { save(clearAfter: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                NavigationLink(destination: FreeRangeView()) {
                    GPButton(title: "Open Free-range Routine", icon: "sun.max.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                }
            }

            let logs = store.coverage.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
            if !logs.isEmpty {
                GPCard {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionLabel("Pest reduction trend", icon: "chart.bar.fill")
                        MiniBarChart(values: logs.suffix(6).map { Double($0.reduction) },
                                     labels: logs.suffix(6).map { $0.zoneName.prefix(4).description },
                                     tint: GP.clean)
                    }
                }
                HubSectionTitle(text: "Coverage logs (\(logs.count))")
                ForEach(logs.sorted { $0.date > $1.date }) { log in coverageRow(log) }
            }
        }
        .navigationBarTitle("Coverage & Pest", displayMode: .inline)
        .onAppear { if zoneName.isEmpty { zoneName = zones.first?.name ?? "" } }
        .gpToast($showToast, "Coverage logged")
    }

    private func coverageRow(_ log: CoverageLog) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(GP.clean.opacity(0.16)).frame(width: 40, height: 40)
                Text("-\(log.reduction)").font(.system(size: 14, weight: .heavy)).foregroundColor(GP.clean)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(log.zoneName).font(.system(size: 15, weight: .bold)).foregroundColor(GP.textPrimary)
                Text("\(log.beforeLevel) → \(log.afterLevel) · \(log.date.dayMonth)").font(.system(size: 12)).foregroundColor(GP.textMuted)
            }
            Spacer()
            if log.patrolled { Image(systemName: "checkmark.shield.fill").foregroundColor(GP.clean) }
            Button(action: { store.coverage.removeAll { $0.id == log.id }; store.persist() }) {
                Image(systemName: "trash").foregroundColor(GP.danger)
            }
        }
        .padding(12).background(GP.card).cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
    }

    private func save(clearAfter: Bool) {
        let zn = zoneName.isEmpty ? "Yard" : zoneName
        let log = CoverageLog(flockId: store.selectedFlockId, zoneName: zn, patrolled: patrolled,
                              beforeLevel: Int(before), afterLevel: Int(after))
        store.coverage.append(log)
        // reflect coverage onto the zone
        if patrolled, let i = store.zones.firstIndex(where: { $0.name == zn && ($0.flockId == store.selectedFlockId) }) {
            store.zones[i].patrolled = true
            store.zones[i].pestPressure = max(1, Int(after))
        }
        store.persist()
        settings.haptic(.medium)
        withAnimation { showToast = true }
        if clearAfter { clear() }
    }
    private func clear() { patrolled = true; before = 4; after = 2 }
}

// MARK: - 05 Free-range Routine

struct FreeRangeView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var outTime = Calendar.current.date(bySettingHour: 7, minute: 30, second: 0, of: Date()) ?? Date()
    @State private var roostTime = Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var roostSpot = "Coop"
    @State private var herdIn = false
    @State private var showToast = false

    private let spots = ["Coop", "High roost", "Tree (risky)", "Barn"]

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Manage out and roost times",
                        subtitle: "Guineas love to roost high in trees — track and herd them in.",
                        icon: "sun.max.fill", tint: GP.primary)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    timeRow("Out time", $outTime, "sunrise.fill", GP.action)
                    Divider().background(GP.divider)
                    timeRow("Roost time", $roostTime, "sunset.fill", GP.guinea)
                    SectionLabel("Roost spot")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 9) {
                            ForEach(spots, id: \.self) { s in
                                let on = roostSpot == s
                                Button(action: { withAnimation { roostSpot = s } }) {
                                    Text(s).font(.system(size: 14, weight: .bold))
                                        .foregroundColor(on ? GP.onPrimary : GP.textSecondary)
                                        .padding(.horizontal, 14).padding(.vertical, 10)
                                        .background(on ? GP.primary : GP.bg2).cornerRadius(11)
                                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(on ? Color.clear : GP.cardBorder, lineWidth: 1))
                                }.buttonStyle(PressableStyle())
                            }
                        }
                    }
                    GPToggleRow(title: "Herded in tonight", subtitle: "Got the flock safely into shelter",
                                icon: "house.fill", isOn: $herdIn, tint: GP.clean)
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Save Routine", icon: "checkmark.circle.fill", kind: .primary) { save(clearAfter: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Routine", icon: "checkmark", kind: .clean) { save(clearAfter: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { herdIn = false }
                }
                NavigationLink(destination: AlarmNoiseView()) {
                    GPButton(title: "Open Alarm & Noise", icon: "bell.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                }
            }

            let mine = store.routines.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
            if !mine.isEmpty {
                HubSectionTitle(text: "Routines (\(mine.count))")
                ForEach(mine.sorted { $0.date > $1.date }) { r in
                    HStack(spacing: 12) {
                        Image(systemName: r.herdInDone ? "checkmark.circle.fill" : "moon.stars.fill")
                            .foregroundColor(r.herdInDone ? GP.clean : GP.guinea).frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Out \(r.outTime.timeLabel) · Roost \(r.roostTime.timeLabel)")
                                .font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary)
                            Text("\(r.roostSpot) · \(r.date.dayMonth)").font(.system(size: 12)).foregroundColor(GP.textMuted)
                        }
                        Spacer()
                        Button(action: { store.routines.removeAll { $0.id == r.id }; store.persist() }) {
                            Image(systemName: "trash").foregroundColor(GP.danger)
                        }
                    }
                    .padding(12).background(GP.card).cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
                }
            }
        }
        .navigationBarTitle("Free-range Routine", displayMode: .inline)
        .gpToast($showToast, "Routine saved")
    }

    private func timeRow(_ label: String, _ binding: Binding<Date>, _ icon: String, _ tint: Color) -> some View {
        HStack {
            Image(systemName: icon).foregroundColor(tint).frame(width: 24)
            Text(label).font(.system(size: 15, weight: .semibold)).foregroundColor(GP.textPrimary)
            Spacer()
            DatePicker("", selection: binding, displayedComponents: .hourAndMinute)
                .labelsHidden().datePickerStyle(CompactDatePickerStyle())
        }
    }

    private func save(clearAfter: Bool) {
        let r = RoutineEntry(flockId: store.selectedFlockId, outTime: outTime, roostTime: roostTime,
                             roostSpot: roostSpot, herdInDone: herdIn)
        store.routines.append(r); store.persist()
        settings.haptic(.medium)
        withAnimation { showToast = true }
        if clearAfter { herdIn = false }
    }
}

// MARK: - 06 Alarm & Noise

struct AlarmNoiseView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var event = ""
    @State private var trigger = "Aerial predator"
    @State private var time = Date()
    @State private var note = ""
    @State private var showToast = false

    private let triggers = ["Aerial predator", "Ground predator", "Stranger", "Vehicle", "Other birds", "Unknown"]

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Log guard alarms and noise",
                        subtitle: "Guineas are loud sentries — record alarms and neighbour notes.",
                        icon: "bell.fill", tint: GP.action)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    GPTextField(title: "Alarm event", placeholder: "e.g. Loud call at the fence", text: $event, icon: "bell.fill")
                    SectionLabel("Trigger")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 9) {
                            ForEach(triggers, id: \.self) { t in
                                let on = trigger == t
                                Button(action: { withAnimation { trigger = t } }) {
                                    Text(t).font(.system(size: 13, weight: .bold))
                                        .foregroundColor(on ? GP.onAction : GP.textSecondary)
                                        .padding(.horizontal, 13).padding(.vertical, 9)
                                        .background(on ? GP.action : GP.bg2).cornerRadius(11)
                                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(on ? Color.clear : GP.cardBorder, lineWidth: 1))
                                }.buttonStyle(PressableStyle())
                            }
                        }
                    }
                    HStack {
                        Image(systemName: "clock.fill").foregroundColor(GP.action).frame(width: 24)
                        Text("Time").font(.system(size: 15, weight: .semibold)).foregroundColor(GP.textPrimary)
                        Spacer()
                        DatePicker("", selection: $time, displayedComponents: [.date, .hourAndMinute])
                            .labelsHidden().datePickerStyle(CompactDatePickerStyle())
                    }
                    GPNotesField(title: "Neighbour note", text: $note)
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Log Alarm", icon: "bell.badge.fill", kind: .action) { save(clearAfter: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Alarm", icon: "checkmark", kind: .clean) { save(clearAfter: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                NavigationLink(destination: KeetBroodingView()) {
                    GPButton(title: "Open Keet Brooding", icon: "thermometer", kind: .ghost, action: {}).allowsHitTesting(false)
                }
            }

            let mine = store.alarms.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
            if !mine.isEmpty {
                HubSectionTitle(text: "Alarms (\(mine.count))")
                ForEach(mine.sorted { $0.time > $1.time }) { a in
                    HStack(spacing: 12) {
                        ZStack { Circle().fill(GP.action.opacity(0.16)).frame(width: 40, height: 40)
                            Image(systemName: "bell.fill").foregroundColor(GP.action) }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(a.event.isEmpty ? a.trigger : a.event).font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary).lineLimit(1)
                            Text("\(a.trigger) · \(a.time.dayMonth) \(a.time.timeLabel)").font(.system(size: 12)).foregroundColor(GP.textMuted)
                        }
                        Spacer()
                        Button(action: { store.alarms.removeAll { $0.id == a.id }; store.persist() }) {
                            Image(systemName: "trash").foregroundColor(GP.danger)
                        }
                    }
                    .padding(12).background(GP.card).cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
                }
            }
        }
        .navigationBarTitle("Alarm & Noise", displayMode: .inline)
        .gpToast($showToast, "Alarm logged")
    }

    private func save(clearAfter: Bool) {
        let a = AlarmEvent(flockId: store.selectedFlockId, event: event, trigger: trigger, time: time, neighbourNote: note)
        store.alarms.append(a); store.persist()
        settings.haptic(.medium)
        withAnimation { showToast = true }
        if clearAfter { clear() }
    }
    private func clear() { event = ""; trigger = "Aerial predator"; time = Date(); note = "" }
}

// MARK: - 08 Predator Alarm

struct PredatorAlarmView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var sighting = ""
    @State private var alarmGiven = true
    @State private var nightSecured = false
    @State private var action = ""
    @State private var showToast = false

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Use the alarm role, secure them at night",
                        subtitle: "Alarms protect the homestead — but secure the flock after dark.",
                        icon: "exclamationmark.triangle.fill", tint: GP.danger)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    GPTextField(title: "Predator sighting", placeholder: "e.g. Fox at dusk", text: $sighting, icon: "eye.fill")
                    GPToggleRow(title: "Alarm given", subtitle: "Flock raised the warning call",
                                icon: "bell.badge.fill", isOn: $alarmGiven, tint: GP.action)
                    GPToggleRow(title: "Secured at night", subtitle: "Closed in shelter, not roosting in trees",
                                icon: "lock.fill", isOn: $nightSecured, tint: GP.clean)
                    GPTextField(title: "Action taken", placeholder: "e.g. Closed coop early", text: $action, icon: "checkmark.shield.fill")
                    if !nightSecured {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(GP.danger)
                            Text("Unsecured at night — guineas are vulnerable roosting outside.")
                                .font(.system(size: 12, weight: .semibold)).foregroundColor(GP.danger)
                        }
                        .padding(10).background(GP.danger.opacity(0.12)).cornerRadius(10)
                    }
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Save Alert", icon: "checkmark.circle.fill", kind: .primary) { save(clearAfter: true) }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Alert", icon: "checkmark", kind: .clean) { save(clearAfter: false) }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
                }
                NavigationLink(destination: ForageSupplementView()) {
                    GPButton(title: "Open Forage & Supplement", icon: "leaf.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                }
            }

            let mine = store.predators.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
            if !mine.isEmpty {
                HubSectionTitle(text: "Alerts (\(mine.count))")
                ForEach(mine.sorted { $0.date > $1.date }) { p in
                    HStack(spacing: 12) {
                        ZStack { Circle().fill((p.nightSecured ? GP.clean : GP.danger).opacity(0.16)).frame(width: 40, height: 40)
                            Image(systemName: p.nightSecured ? "lock.fill" : "exclamationmark.triangle.fill")
                                .foregroundColor(p.nightSecured ? GP.clean : GP.danger) }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.sighting).font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary).lineLimit(1)
                            Text("\(p.nightSecured ? "Secured" : "Unsecured") · \(p.date.dayMonth)").font(.system(size: 12)).foregroundColor(GP.textMuted)
                        }
                        Spacer()
                        Button(action: { store.predators.removeAll { $0.id == p.id }; store.persist() }) {
                            Image(systemName: "trash").foregroundColor(GP.danger)
                        }
                    }
                    .padding(12).background(GP.card).cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
                }
            }
        }
        .navigationBarTitle("Predator Alarm", displayMode: .inline)
        .gpToast($showToast, "Alert saved")
    }

    private func save(clearAfter: Bool) {
        let p = PredatorAlert(flockId: store.selectedFlockId, sighting: sighting, alarmGiven: alarmGiven,
                              nightSecured: nightSecured, action: action)
        store.predators.append(p); store.persist()
        settings.haptic(.medium)
        withAnimation { showToast = true }
        if clearAfter { clear() }
    }
    private func clear() { sighting = ""; alarmGiven = true; nightSecured = false; action = "" }
}
