//
//  OnboardingView.swift
//  GuineaPatrol
//
//  4-screen "patrol-sweep" onboarding. Each screen has a unique interaction:
//  O1 tap-to-burst, O2 drag-to-size, O3 scroll-driven sweep, O4 hold-to-load.
//  Choices configure the first flock, zones and record. Looping animations
//  are reset on .onDisappear.
//

import SwiftUI

// MARK: - Draft model carried through the flow

struct OnboardingDraft {
    var goal: FlockGoal = .tickControl
    var frequency: UseFrequency = .daily
    var size: FlockSize = .medium
    var flockName: String = "My Flock"
    var adults: Double = 12
    var keets: Double = 4
    var ageWeeks: Double = 4
    var zoneTypes: Set<ZoneType> = [.garden, .perimeter, .orchard]
    var zonePriority: Priority = .high
    var recordTitle: String = "First yard scan"
    var firstChoice: Int = 0   // 0 create / 1 sample / 2 empty
}

// MARK: - Flow container

struct OnboardingFlow: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager

    @State private var page = 0
    @State private var draft = OnboardingDraft()

    private let titles = ["Enter Tick Control", "Set Flock", "Set Patrol Zones", "Create Record"]

    var body: some View {
        ZStack {
            GP.bgGradient.ignoresSafeArea()

            TabView(selection: $page) {
                OnboardGoal(draft: $draft).tag(0)
                OnboardFlock(draft: $draft).tag(1)
                OnboardZones(draft: $draft).tag(2)
                OnboardRecord(draft: $draft).tag(3)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            .animation(.easeInOut, value: page)

            VStack {
                // Skip — always visible
                HStack {
                    Spacer()
                    Button(action: finish) {
                        Text("Skip").font(.system(size: 15, weight: .bold)).foregroundColor(GP.textSecondary)
                            .padding(.horizontal, 14).padding(.vertical, 7)
                            .background(GP.card).cornerRadius(20)
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(GP.cardBorder, lineWidth: 1))
                    }
                }
                .padding(.horizontal, 18).padding(.top, 8)

                Spacer()

                // Dots + Next
                VStack(spacing: 16) {
                    HStack(spacing: 8) {
                        ForEach(0..<4) { i in
                            Capsule()
                                .fill(i == page ? GP.primary : GP.cardBorder)
                                .frame(width: i == page ? 22 : 8, height: 8)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: page)
                        }
                    }
                    HStack(spacing: 12) {
                        if page > 0 {
                            GPButton(title: "Back", icon: "chevron.left", kind: .secondary, fullWidth: false) {
                                settings.haptic()
                                withAnimation { page -= 1 }
                            }
                        }
                        GPButton(title: page == 3 ? "Create Record" : titles[page],
                                 icon: page == 3 ? "checkmark.circle.fill" : "chevron.right",
                                 kind: page == 3 ? .clean : .primary) {
                            settings.haptic(.medium)
                            if page < 3 { withAnimation { page += 1 } } else { finish() }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 20)
            }
        }
    }

    private func finish() {
        // Build the flock from the draft.
        var flock = Flock(name: draft.flockName.isEmpty ? "My Flock" : draft.flockName,
                          goal: draft.goal, frequency: draft.frequency,
                          adults: Int(draft.adults), keets: Int(draft.keets),
                          ageWeeks: Int(draft.ageWeeks),
                          notes: "Created during onboarding.",
                          status: Int(draft.keets) > 0 ? .brooding : .active)

        if draft.firstChoice == 1 {
            store.loadSample()            // sample replaces the manual draft
        } else {
            store.addFlock(flock)
            store.select(flock)
            // zones
            var order = 1
            for t in draft.zoneTypes.sorted(by: { $0.rawValue < $1.rawValue }) {
                let z = PatrolZone(flockId: flock.id, name: t.rawValue, type: t,
                                   areaValue: t == .orchard ? 200 : 80,
                                   pestPressure: t == .garden ? 5 : 3,
                                   priority: draft.zonePriority, coverageOrder: order)
                store.zones.append(z)
                order += 1
            }
            if draft.firstChoice == 0 {
                store.markups.append(YardMarkup(flockId: flock.id, caption: draft.recordTitle,
                                                markType: "Pest zone", severity: 4))
            }
            store.persist()
        }

        // A sensible default reminder.
        if settings.notificationsEnabled {
            notifications.requestAuthorization { granted in
                if granted {
                    var fire = Calendar.current.date(bySettingHour: settings.reminderHour, minute: 0, second: 0, of: Date()) ?? Date()
                    if fire < Date() { fire = fire.addingTimeInterval(86400) }
                    let r = ReminderItem(type: .herdIn, fireDate: fire, scope: "All flocks", repeatRule: .daily)
                    store.reminders.append(r)
                    store.persist()
                    notifications.schedule(r)
                }
            }
        }

        withAnimation { hasCompletedOnboarding = true }
    }
}

// MARK: - O1  Goal (tap to burst pests)

struct OnboardGoal: View {
    @Binding var draft: OnboardingDraft
    @State private var cleared = false
    @State private var bob = false
    @State private var isVisible = false

    private let dots: [CGPoint] = [
        .init(x: 0.2, y: 0.3), .init(x: 0.45, y: 0.6), .init(x: 0.7, y: 0.35),
        .init(x: 0.85, y: 0.7), .init(x: 0.32, y: 0.78), .init(x: 0.6, y: 0.18)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Spacer().frame(height: 40)
                Text("Guinea Patrol Entry")
                    .font(.system(size: 28, weight: .heavy)).foregroundColor(GP.textPrimary)
                Text("Turn a guinea flock into a clear patrol plan. No sign-up — everything stays on your device.")
                    .font(.system(size: 15)).foregroundColor(GP.textSecondary)

                // Interactive scene: tap the flock to sweep pests
                GeometryReader { geo in
                    let w = geo.size.width, h = geo.size.height
                    ZStack {
                        RoundedRectangle(cornerRadius: 20).fill(GP.bg2)
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(GP.cardBorder, lineWidth: 1))
                        ForEach(0..<dots.count, id: \.self) { i in
                            TickGlyph(color: GP.danger)
                                .frame(width: 18, height: 18)
                                .position(x: w * dots[i].x, y: h * dots[i].y)
                                .scaleEffect(cleared ? 0.1 : 1)
                                .opacity(cleared ? 0 : 1)
                                .animation(.spring(response: 0.5, dampingFraction: 0.6)
                                            .delay(Double(i) * 0.05), value: cleared)
                        }
                        if cleared {
                            RoundedRectangle(cornerRadius: 16).fill(GP.clean.opacity(0.15)).padding(6)
                        }
                        VStack(spacing: 4) {
                            HStack(spacing: -6) {
                                ForEach(0..<3) { _ in GuineaFowl().frame(width: 40, height: 40) }
                            }
                            .offset(y: bob ? -3 : 3)
                            Text(cleared ? "Yard clear!" : "Tap the flock")
                                .font(.system(size: 12, weight: .heavy))
                                .foregroundColor(cleared ? GP.clean : GP.textSecondary)
                        }
                        .position(x: w * 0.5, y: h * 0.5)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation { cleared.toggle() }
                    }
                }
                .frame(height: 190)

                SectionLabel("Flock Goal", icon: "target")
                ChipSelector(options: FlockGoal.allCases, selection: $draft.goal,
                             label: { $0.rawValue }, icon: { $0.icon })

                SectionLabel("Use Frequency", icon: "clock.fill")
                ChipSelector(options: UseFrequency.allCases, selection: $draft.frequency,
                             label: { $0.rawValue }, tint: GP.guinea)

                Text("Your goal shapes the sections you'll see — patrol, alarms or eggs.")
                    .font(.system(size: 12)).foregroundColor(GP.textMuted)
                    .padding(.bottom, 150)
            }
            .padding(.horizontal, 22)
        }
        .onAppear {
            isVisible = true
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { bob = true }
        }
        .onDisappear { isVisible = false; bob = false }
    }
}

// MARK: - O2  Flock (drag to size)

struct OnboardFlock: View {
    @Binding var draft: OnboardingDraft
    @State private var dragX: CGFloat = 0
    @State private var trackW: CGFloat = 1

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Spacer().frame(height: 40)
                Text("Flock Setup")
                    .font(.system(size: 28, weight: .heavy)).foregroundColor(GP.textPrimary)
                Text("Add your guineas — adults and delicate keets. Drag to size the flock.")
                    .font(.system(size: 15)).foregroundColor(GP.textSecondary)

                // flock visualization
                GPCard {
                    VStack(spacing: 14) {
                        let count = max(1, min(12, Int(draft.adults / 4) + 1))
                        HStack(spacing: 2) {
                            ForEach(0..<count, id: \.self) { _ in
                                GuineaFowl().frame(width: 26, height: 26)
                            }
                        }
                        .frame(height: 36)
                        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: count)

                        // drag track
                        GeometryReader { geo in
                            let w = geo.size.width
                            ZStack(alignment: .leading) {
                                Capsule().fill(GP.bg3).frame(height: 10)
                                Capsule().fill(GP.primary).frame(width: max(0, dragX), height: 10)
                                Circle()
                                    .fill(GP.card)
                                    .frame(width: 30, height: 30)
                                    .overlay(Circle().stroke(GP.primary, lineWidth: 3))
                                    .shadow(color: GP.softShadow, radius: 4, y: 2)
                                    .offset(x: max(0, min(w - 30, dragX - 15)))
                                    .gesture(
                                        DragGesture()
                                            .onChanged { v in
                                                trackW = w
                                                dragX = min(max(0, v.location.x), w)
                                                draft.adults = Double(Int((dragX / w) * 40))
                                            }
                                    )
                            }
                            .onAppear {
                                trackW = w
                                dragX = CGFloat(draft.adults / 40) * w
                            }
                        }
                        .frame(height: 30)

                        HStack {
                            Text("Adults").font(.system(size: 13, weight: .semibold)).foregroundColor(GP.textSecondary)
                            Spacer()
                            Text("\(Int(draft.adults))")
                                .font(.system(size: 22, weight: .heavy)).foregroundColor(GP.primary)
                        }
                    }
                }

                SectionLabel("Quick size", icon: "square.grid.2x2.fill")
                ChipSelector(options: FlockSize.allCases, selection: $draft.size, label: { $0.rawValue })
                    .onChange(of: draft.size) { s in
                        draft.adults = Double(s.defaultAdults)
                        dragX = CGFloat(draft.adults / 40) * trackW
                    }

                GPCard {
                    VStack(spacing: 16) {
                        GPStepperRow(title: "Keets (chicks)", value: Binding(
                            get: { Int(draft.keets) }, set: { draft.keets = Double($0) }),
                            range: 0...60, icon: "heart.fill")
                        Divider().background(GP.divider)
                        GPSliderRow(title: "Age", value: $draft.ageWeeks, range: 0...20, step: 1, unit: "weeks", tint: GP.guinea)
                    }
                }
                Spacer().frame(height: 150)
            }
            .padding(.horizontal, 22)
        }
    }
}

// MARK: - O3  Zones (scroll-driven sweep)

struct OnboardZones: View {
    @Binding var draft: OnboardingDraft
    @State private var progress: CGFloat = 0    // 0...1 driven by scroll

    private let zoneList = ZoneType.allCases

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Spacer().frame(height: 40)
                Text("Patrol Zones")
                    .font(.system(size: 28, weight: .heavy)).foregroundColor(GP.textPrimary)
                Text("Map the yard zones to patrol. Scroll to send the flock across — pests clear behind them.")
                    .font(.system(size: 15)).foregroundColor(GP.textSecondary)

                // scroll-driven sweep banner
                GeometryReader { geo in
                    let w = geo.size.width
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 16).fill(GP.bg2)
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(GP.cardBorder, lineWidth: 1))
                        RoundedRectangle(cornerRadius: 14).fill(GP.clean.opacity(0.18))
                            .frame(width: max(0, w * progress)).padding(4)
                        ForEach(0..<5, id: \.self) { i in
                            let x = CGFloat(i) / 5 + 0.08
                            let cleared = progress > x
                            Group {
                                if cleared {
                                    Circle().fill(GP.clean).frame(width: 12, height: 12)
                                } else {
                                    TickGlyph(color: GP.danger).frame(width: 15, height: 15)
                                }
                            }
                            .position(x: w * x, y: 32)
                        }
                        GuineaFowl().frame(width: 36, height: 36)
                            .position(x: max(18, min(w - 18, w * progress)), y: 32)
                    }
                }
                .frame(height: 64)

                // scroll tracker (invisible) → drives progress
                GeometryReader { proxy -> Color in
                    let minY = proxy.frame(in: .named("zonescroll")).minY
                    DispatchQueue.main.async {
                        let p = min(max(-minY / 240, 0), 1)
                        if abs(p - progress) > 0.001 { progress = p }
                    }
                    return Color.clear
                }
                .frame(height: 1)

                SectionLabel("Tap to include zones", icon: "map.fill")
                ForEach(zoneList) { zone in
                    let on = draft.zoneTypes.contains(zone)
                    Button(action: {
                        if on { draft.zoneTypes.remove(zone) } else { draft.zoneTypes.insert(zone) }
                    }) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12).fill((on ? GP.primary : GP.guinea).opacity(0.16))
                                    .frame(width: 46, height: 46)
                                Image(systemName: zone.icon).font(.system(size: 19, weight: .bold))
                                    .foregroundColor(on ? GP.primary : GP.guinea)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(zone.rawValue).font(.system(size: 16, weight: .bold)).foregroundColor(GP.textPrimary)
                                Text(on ? "In the patrol plan" : "Tap to add").font(.system(size: 12)).foregroundColor(GP.textMuted)
                            }
                            Spacer()
                            Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 22)).foregroundColor(on ? GP.clean : GP.cardBorder)
                        }
                        .padding(14).background(GP.card).cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(on ? GP.primary.opacity(0.5) : GP.cardBorder, lineWidth: on ? 1.5 : 1))
                    }
                    .buttonStyle(PressableStyle())
                }

                SectionLabel("Priority (pest pressure)", icon: "exclamationmark.triangle.fill")
                ChipSelector(options: Priority.allCases, selection: $draft.zonePriority,
                             label: { $0.label }, tint: GP.action)

                Spacer().frame(height: 170)
            }
            .padding(.horizontal, 22)
        }
        .coordinateSpace(name: "zonescroll")
    }
}

// MARK: - O4  First record (hold to load)

struct OnboardRecord: View {
    @Binding var draft: OnboardingDraft
    @State private var holdProgress: CGFloat = 0
    @State private var holdTimer: Timer?
    @State private var sampleLoaded = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Spacer().frame(height: 40)
                Text("First Record")
                    .font(.system(size: 28, weight: .heavy)).foregroundColor(GP.textPrimary)
                Text("Create one record now, load a sample yard, or start empty.")
                    .font(.system(size: 15)).foregroundColor(GP.textSecondary)

                // choice cards
                VStack(spacing: 10) {
                    choiceRow(0, "Create Now", "Start a record with your title", "square.and.pencil", GP.primary)
                    choiceRow(1, "Use Sample", "Demo yard with zones, keets & alarms", "sparkles", GP.action)
                    choiceRow(2, "Start Empty", "Just the flock, add records later", "tray.fill", GP.guinea)
                }

                if draft.firstChoice == 0 {
                    GPTextField(title: "Record Title", placeholder: "First yard scan",
                                text: $draft.recordTitle, icon: "doc.text.fill")
                        .transition(.opacity)
                }

                if draft.firstChoice == 1 {
                    // hold-to-load unique gesture
                    VStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16).fill(GP.bg2)
                                .frame(height: 64)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(GP.cardBorder, lineWidth: 1))
                            GeometryReader { geo in
                                RoundedRectangle(cornerRadius: 16).fill(GP.action.opacity(0.25))
                                    .frame(width: geo.size.width * holdProgress)
                            }
                            .frame(height: 64).cornerRadius(16)
                            HStack(spacing: 8) {
                                Image(systemName: sampleLoaded ? "checkmark.circle.fill" : "hand.tap.fill")
                                    .foregroundColor(sampleLoaded ? GP.clean : GP.action)
                                Text(sampleLoaded ? "Sample ready" : "Press & hold to preview")
                                    .font(.system(size: 15, weight: .bold)).foregroundColor(GP.textPrimary)
                            }
                        }
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { _ in startHold() }
                                .onEnded { _ in endHold() }
                        )
                        Text("This is a preview gesture — the sample loads when you tap Create Record.")
                            .font(.system(size: 11)).foregroundColor(GP.textMuted)
                    }
                    .transition(.opacity)
                }

                GPCard {
                    HStack(spacing: 12) {
                        Image(systemName: "lock.fill").foregroundColor(GP.clean)
                        Text("Private by design — records, photos and PDFs stay on this device. Export only when you choose.")
                            .font(.system(size: 12.5)).foregroundColor(GP.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer().frame(height: 150)
            }
            .padding(.horizontal, 22)
        }
        .onDisappear { holdTimer?.invalidate(); holdTimer = nil; holdProgress = 0 }
    }

    private func choiceRow(_ idx: Int, _ title: String, _ sub: String, _ icon: String, _ tint: Color) -> some View {
        let on = draft.firstChoice == idx
        return Button(action: { withAnimation { draft.firstChoice = idx } }) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(tint.opacity(0.16)).frame(width: 46, height: 46)
                    Image(systemName: icon).font(.system(size: 19, weight: .bold)).foregroundColor(tint)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 16, weight: .bold)).foregroundColor(GP.textPrimary)
                    Text(sub).font(.system(size: 12)).foregroundColor(GP.textMuted)
                }
                Spacer()
                Image(systemName: on ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 22)).foregroundColor(on ? tint : GP.cardBorder)
            }
            .padding(14).background(GP.card).cornerRadius(16)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(on ? tint.opacity(0.5) : GP.cardBorder, lineWidth: on ? 1.5 : 1))
        }
        .buttonStyle(PressableStyle())
    }

    private func startHold() {
        guard holdTimer == nil, !sampleLoaded else { return }
        holdTimer = Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { _ in
            holdProgress += 0.02
            if holdProgress >= 1 {
                holdProgress = 1
                withAnimation { sampleLoaded = true }
                holdTimer?.invalidate(); holdTimer = nil
            }
        }
    }
    private func endHold() {
        holdTimer?.invalidate(); holdTimer = nil
        if !sampleLoaded { withAnimation { holdProgress = 0 } }
    }
}
