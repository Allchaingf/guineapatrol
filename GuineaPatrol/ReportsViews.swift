//
//  ReportsViews.swift
//  GuineaPatrol
//
//  Reports tab: hub + Reminders Center (16), Records Signoff (17),
//  Reports & Export with real PDF generation (18).
//

import SwiftUI
import UIKit

// MARK: - Reports tab hub

struct ReportsTab: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        GPScreen {
            ActiveFlockBar()

            let fid = store.selectedFlockId
            GPCard {
                VStack(alignment: .leading, spacing: 14) {
                    SectionLabel("Season analytics", icon: "chart.pie.fill")
                    HStack(spacing: 16) {
                        ProgressRing(progress: store.coveragePercent(for: fid) / 100, tint: GP.guinea,
                                     label: "\(Int(store.coveragePercent(for: fid)))%", caption: "Coverage")
                            .frame(width: 96, height: 96)
                        ProgressRing(progress: store.flockHealth(for: fid) / 100, tint: GP.clean,
                                     label: "\(Int(store.flockHealth(for: fid)))%", caption: "Health")
                            .frame(width: 96, height: 96)
                    }
                    .frame(maxWidth: .infinity)
                    Divider().background(GP.divider)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        miniStat("Avg pest drop", String(format: "%.1f", store.avgPestReduction(for: fid)), "arrow.down.right", GP.clean)
                        miniStat("Guard alarms", "\(store.alarmCount(for: fid))", "bell.fill", GP.action)
                        miniStat("Eggs", "\(store.eggsCollected(for: fid))", "fork.knife", GP.primary)
                        miniStat("Worst zone", store.worstZone(for: fid)?.name ?? "—", "exclamationmark.triangle.fill", GP.danger)
                    }
                }
            }

            HubSectionTitle(text: "Reports & records")
            NavigationLink(destination: ReportsExportView()) {
                HubCard(title: "Reports & Export", subtitle: "Build a clean local report or PDF",
                        icon: "doc.text.fill", tint: GP.primary, hot: true)
            }
            NavigationLink(destination: RemindersCenterView()) {
                HubCard(title: "Reminders Center", subtitle: "Local nudges for patrol, keets and eggs",
                        icon: "bell.badge.fill", tint: GP.action, badge: "\(store.reminders.count)")
            }
            NavigationLink(destination: RecordsSignoffView()) {
                HubCard(title: "Records Signoff", subtitle: "Record the season result and sign off",
                        icon: "signature", tint: GP.olive, badge: "\(store.signoffs.count)")
            }
        }
        .navigationBarTitle("Reports", displayMode: .large)
        .navigationBarItems(trailing: NavigationLink(destination: SettingsView()) {
            Image(systemName: "gearshape.fill").foregroundColor(GP.primaryActive)
        })
    }

    private func miniStat(_ label: String, _ value: String, _ icon: String, _ tint: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(tint).frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(value).font(.system(size: 15, weight: .heavy)).foregroundColor(GP.textPrimary).lineLimit(1).minimumScaleFactor(0.6)
                Text(label).font(.system(size: 11)).foregroundColor(GP.textMuted)
            }
            Spacer()
        }
        .padding(10).background(GP.bg2).cornerRadius(12)
    }
}

// MARK: - 16 Reminders Center

struct RemindersCenterView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager

    @State private var type: ReminderType = .herdIn
    @State private var when = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var scope = "All flocks"
    @State private var rule: RepeatRule = .daily
    @State private var showToast = false
    @State private var toastText = "Reminder added"

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Local nudges for patrol and keets",
                        subtitle: "Herd in before dark, check zones, warm the keets, collect eggs.",
                        icon: "bell.badge.fill", tint: GP.action)

            if !notifications.authorized {
                GPCard {
                    HStack(spacing: 10) {
                        Image(systemName: "bell.slash.fill").foregroundColor(GP.warn)
                        Text("Allow notifications to receive these reminders.")
                            .font(.system(size: 13)).foregroundColor(GP.textSecondary)
                        Spacer()
                        Button("Allow") { notifications.requestAuthorization() }
                            .font(.system(size: 13, weight: .bold)).foregroundColor(GP.primaryActive)
                    }
                }
            }

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    SectionLabel("Reminder type")
                    VStack(spacing: 8) {
                        ForEach(ReminderType.allCases) { t in
                            let on = type == t
                            Button(action: { withAnimation { type = t } }) {
                                HStack(spacing: 12) {
                                    Image(systemName: t.icon).foregroundColor(on ? GP.action : GP.textMuted).frame(width: 26)
                                    Text(t.rawValue).font(.system(size: 14, weight: .semibold)).foregroundColor(GP.textPrimary)
                                    Spacer()
                                    Image(systemName: on ? "largecircle.fill.circle" : "circle").foregroundColor(on ? GP.action : GP.cardBorder)
                                }
                                .padding(10).background(on ? GP.action.opacity(0.10) : GP.bg2).cornerRadius(10)
                            }.buttonStyle(PressableStyle())
                        }
                    }
                    HStack {
                        Image(systemName: "clock.fill").foregroundColor(GP.action).frame(width: 24)
                        Text("When").font(.system(size: 15, weight: .semibold)).foregroundColor(GP.textPrimary)
                        Spacer()
                        DatePicker("", selection: $when, displayedComponents: rule == .once ? [.date, .hourAndMinute] : .hourAndMinute)
                            .labelsHidden().datePickerStyle(CompactDatePickerStyle())
                    }
                    GPTextField(title: "Flock / Zone", placeholder: "All flocks", text: $scope, icon: "tag.fill")
                    SectionLabel("Repeat")
                    ChipSelector(options: RepeatRule.allCases, selection: $rule, label: { $0.rawValue }, tint: GP.guinea)
                }
            }

            VStack(spacing: 10) {
                GPButton(title: "Add Reminder", icon: "plus.circle.fill", kind: .action) { add() }
                HStack(spacing: 10) {
                    GPButton(title: "Keep Reminders", icon: "checkmark", kind: .clean) { notifications.rescheduleAll(store.reminders); toastText = "Reminders rescheduled"; withAnimation { showToast = true } }
                    GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { scope = "All flocks"; rule = .daily }
                }
                NavigationLink(destination: ReportsExportView()) {
                    GPButton(title: "Open Reports", icon: "doc.text.fill", kind: .ghost, action: {}).allowsHitTesting(false)
                }
            }

            if !store.reminders.isEmpty {
                HubSectionTitle(text: "Scheduled (\(store.reminders.count))")
                ForEach(store.reminders) { r in reminderRow(r) }
            }
        }
        .navigationBarTitle("Reminders", displayMode: .inline)
        .onAppear { notifications.refreshAuthorization() }
        .gpToast($showToast, toastText)
    }

    private func reminderRow(_ r: ReminderItem) -> some View {
        HStack(spacing: 12) {
            ZStack { Circle().fill(GP.action.opacity(0.16)).frame(width: 42, height: 42)
                Image(systemName: r.type.icon).foregroundColor(GP.action) }
            VStack(alignment: .leading, spacing: 2) {
                Text(r.type.rawValue).font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary).lineLimit(1)
                Text("\(r.repeatRule.rawValue) · \(r.fireDate.timeLabel) · \(r.scope)").font(.system(size: 12)).foregroundColor(GP.textMuted).lineLimit(1)
            }
            Spacer()
            Toggle("", isOn: Binding(
                get: { r.enabled },
                set: { newVal in
                    if let i = store.reminders.firstIndex(where: { $0.id == r.id }) {
                        store.reminders[i].enabled = newVal
                        store.persist()
                        if newVal { notifications.schedule(store.reminders[i]) } else { notifications.cancel(store.reminders[i]) }
                    }
                }))
                .labelsHidden().toggleStyle(SwitchToggleStyle(tint: GP.clean))
            Button(action: {
                notifications.cancel(r)
                store.reminders.removeAll { $0.id == r.id }; store.persist()
            }) { Image(systemName: "trash").foregroundColor(GP.danger) }
        }
        .padding(12).background(GP.card).cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
    }

    private func add() {
        let r = ReminderItem(type: type, fireDate: when, scope: scope.isEmpty ? "All flocks" : scope, repeatRule: rule, enabled: true)
        store.reminders.append(r); store.persist()
        settings.haptic(.medium)
        if notifications.authorized {
            notifications.schedule(r)
        } else {
            notifications.requestAuthorization { granted in if granted { notifications.schedule(r) } }
        }
        toastText = "Reminder added"; withAnimation { showToast = true }
    }
}

// MARK: - 17 Records Signoff

struct RecordsSignoffView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var reviewer = ""
    @State private var result = "Approved"
    @State private var comment = ""
    @State private var strokes: [[CGPointCodable]] = []
    @State private var showToast = false

    private let results = ["Approved", "Needs work", "Rejected"]

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Record the season result and sign off",
                        subtitle: "A local, signed record you can reopen and export to PDF.",
                        icon: "signature", tint: GP.olive)
            formCard
            actionButtons
            signoffsList
        }
        .navigationBarTitle("Records Signoff", displayMode: .inline)
        .gpToast($showToast, "Season signed off")
    }

    private var formCard: some View {
        GPCard {
            VStack(alignment: .leading, spacing: 16) {
                GPTextField(title: "Reviewer", placeholder: "Your name", text: $reviewer, icon: "person.fill")
                SectionLabel("Result")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 9) {
                        ForEach(results, id: \.self) { r in resultChip(r) }
                    }
                }
                GPNotesField(title: "Comment", text: $comment)
                SectionLabel("Signature")
                SignaturePad(strokes: $strokes)
            }
        }
    }

    private func resultChip(_ r: String) -> some View {
        let on = result == r
        let c: Color = r == "Approved" ? GP.clean : (r == "Rejected" ? GP.danger : GP.warn)
        return Button(action: { withAnimation { result = r } }) {
            Text(r).font(.system(size: 14, weight: .bold))
                .foregroundColor(on ? .white : GP.textSecondary)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(on ? c : GP.bg2).cornerRadius(11)
                .overlay(RoundedRectangle(cornerRadius: 11).stroke(on ? Color.clear : GP.cardBorder, lineWidth: 1))
        }.buttonStyle(PressableStyle())
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            GPButton(title: "Approve Season", icon: "checkmark.seal.fill", kind: .clean) { save(clearAfter: true) }
            HStack(spacing: 10) {
                GPButton(title: "Keep Record", icon: "checkmark", kind: .primary) { save(clearAfter: false) }
                GPButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .secondary) { clear() }
            }
            NavigationLink(destination: ReportsExportView()) {
                GPButton(title: "Open Reports", icon: "doc.text.fill", kind: .ghost, action: {}).allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder private var signoffsList: some View {
        let mine = store.signoffs.filter { store.selectedFlockId == nil || $0.flockId == store.selectedFlockId }
        if !mine.isEmpty {
            HubSectionTitle(text: "Signoffs (\(mine.count))")
            ForEach(mine.sorted { $0.date > $1.date }) { s in signoffRow(s) }
        }
    }

    private func signoffRow(_ s: SignoffRecord) -> some View {
        HStack(spacing: 12) {
            ZStack { Circle().fill(GP.olive.opacity(0.16)).frame(width: 42, height: 42)
                Image(systemName: "signature").foregroundColor(GP.olive) }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(s.result) · \(s.reviewer.isEmpty ? "Unsigned" : s.reviewer)").font(.system(size: 14, weight: .bold)).foregroundColor(GP.textPrimary)
                Text(s.date.shortLabel).font(.system(size: 12)).foregroundColor(GP.textMuted)
            }
            Spacer()
            Button(action: { store.signoffs.removeAll { $0.id == s.id }; store.persist() }) {
                Image(systemName: "trash").foregroundColor(GP.danger)
            }
        }
        .padding(12).background(GP.card).cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1))
    }

    private func save(clearAfter: Bool) {
        let s = SignoffRecord(flockId: store.selectedFlockId, reviewer: reviewer, result: result,
                              comment: comment, signature: strokes)
        store.signoffs.append(s); store.persist()
        settings.haptic(.medium)
        withAnimation { showToast = true }
        if clearAfter { clear() }
    }
    private func clear() { reviewer = ""; result = "Approved"; comment = ""; strokes = [] }
}

// MARK: - 18 Reports & Export

struct ReportsExportView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings

    @State private var period = "This season"
    @State private var includePatrol = true
    @State private var includeKeets = true
    @State private var includeAlarms = true
    @State private var includeEggs = true
    @State private var includeCost = true
    @State private var notes = ""
    @State private var generated = false
    @State private var pdfURL: URL? = nil
    @State private var shareItem: ShareItem? = nil
    @State private var showToast = false
    @State private var toastText = "Report generated"

    private let periods = ["This week", "This month", "This season", "All time"]

    var body: some View {
        GPScreen {
            ScreenIntro(title: "Build a clean local report or PDF",
                        subtitle: "Patrol, pests before/after, keets, alarms and eggs in one document.",
                        icon: "doc.text.fill", tint: GP.primary)

            GPCard {
                VStack(alignment: .leading, spacing: 16) {
                    SectionLabel("Period")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 9) {
                            ForEach(periods, id: \.self) { p in
                                let on = period == p
                                Button(action: { withAnimation { period = p } }) {
                                    Text(p).font(.system(size: 14, weight: .bold))
                                        .foregroundColor(on ? GP.onPrimary : GP.textSecondary)
                                        .padding(.horizontal, 14).padding(.vertical, 10)
                                        .background(on ? GP.primary : GP.bg2).cornerRadius(11)
                                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(on ? Color.clear : GP.cardBorder, lineWidth: 1))
                                }.buttonStyle(PressableStyle())
                            }
                        }
                    }
                    SectionLabel("Include sections")
                    GPToggleRow(title: "Patrol & coverage", icon: "map.fill", isOn: $includePatrol, tint: GP.guinea)
                    GPToggleRow(title: "Keets & brooding", icon: "thermometer", isOn: $includeKeets, tint: GP.primary)
                    GPToggleRow(title: "Alarms & predators", icon: "bell.fill", isOn: $includeAlarms, tint: GP.action)
                    GPToggleRow(title: "Eggs & season", icon: "fork.knife", isOn: $includeEggs, tint: GP.olive)
                    GPToggleRow(title: "Cost & benefit", icon: "dollarsign.circle.fill", isOn: $includeCost, tint: GP.clean)
                    GPNotesField(title: "Notes", text: $notes)
                }
            }

            if generated {
                reportPreview
            }

            VStack(spacing: 10) {
                GPButton(title: "Generate Report", icon: "doc.text.magnifyingglass", kind: .primary) {
                    withAnimation { generated = true }; settings.haptic(.medium)
                    toastText = "Report generated"; withAnimation { showToast = true }
                }
                HStack(spacing: 10) {
                    GPButton(title: "Export PDF", icon: "square.and.arrow.up", kind: .action) { exportPDF() }
                    GPButton(title: "Share Locally", icon: "arrow.up.doc.fill", kind: .secondary) { shareText() }
                }
            }
        }
        .navigationBarTitle("Reports & Export", displayMode: .inline)
        .sheet(item: $shareItem) { item in ActivityView(items: item.items) }
        .gpToast($showToast, toastText)
    }

    private var reportPreview: some View {
        GPCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    GuineaFowl().frame(width: 34, height: 34)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Guinea Patrol Report").font(.system(size: 16, weight: .heavy)).foregroundColor(GP.textPrimary)
                        Text("\(period) · \(Date().shortLabel)").font(.system(size: 11)).foregroundColor(GP.textMuted)
                    }
                }
                Divider().background(GP.divider)
                let fid = store.selectedFlockId
                if includePatrol {
                    reportLine("Zones patrolled", "\(Int(store.coveragePercent(for: fid)))%")
                    reportLine("Avg pest reduction", String(format: "%.1f pts", store.avgPestReduction(for: fid)))
                    reportLine("Worst zone", store.worstZone(for: fid)?.name ?? "—")
                }
                if includeKeets {
                    reportLine("Keets in care", "\(store.keetCount(for: fid))")
                    reportLine("Brooding records", "\(store.brooding.filter { fid == nil || $0.flockId == fid }.count)")
                }
                if includeAlarms {
                    reportLine("Guard alarms", "\(store.alarmCount(for: fid))")
                    reportLine("Predator alerts", "\(store.predators.filter { fid == nil || $0.flockId == fid }.count)")
                }
                if includeEggs { reportLine("Eggs collected", "\(store.eggsCollected(for: fid))") }
                if includeCost { reportLine("Net benefit", "\(settings.currencySymbol)\(Int(store.netBenefit(for: fid)))") }
                if !notes.isEmpty {
                    Divider().background(GP.divider)
                    Text(notes).font(.system(size: 12)).foregroundColor(GP.textSecondary)
                }
            }
        }
        .transition(.opacity)
    }

    private func reportLine(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.system(size: 13)).foregroundColor(GP.textSecondary)
            Spacer()
            Text(value).font(.system(size: 13, weight: .heavy)).foregroundColor(GP.textPrimary)
        }
    }

    private func exportPDF() {
        let url = ReportPDF.build(store: store, settings: settings, period: period, notes: notes,
                                  sections: (includePatrol, includeKeets, includeAlarms, includeEggs, includeCost))
        if let url = url {
            pdfURL = url
            shareItem = ShareItem(items: [url])
            settings.haptic(.medium)
            toastText = "PDF ready"; withAnimation { showToast = true }
        }
    }

    private func shareText() {
        let fid = store.selectedFlockId
        let text = """
        Guinea Patrol — \(period)
        Flock: \(store.selectedFlock?.name ?? "—")
        Zones patrolled: \(Int(store.coveragePercent(for: fid)))%
        Avg pest reduction: \(String(format: "%.1f", store.avgPestReduction(for: fid)))
        Keets in care: \(store.keetCount(for: fid))
        Guard alarms: \(store.alarmCount(for: fid))
        Eggs collected: \(store.eggsCollected(for: fid))
        Net benefit: \(settings.currencySymbol)\(Int(store.netBenefit(for: fid)))
        """
        shareItem = ShareItem(items: [text])
    }
}

struct ShareItem: Identifiable {
    let id = UUID()
    let items: [Any]
}

// MARK: - PDF builder

enum ReportPDF {
    static func build(store: DataStore, settings: AppSettings, period: String, notes: String,
                      sections: (Bool, Bool, Bool, Bool, Bool)) -> URL? {
        let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842) // A4
        let margin: CGFloat = 44
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("GuineaPatrol-Report.pdf")
        let fid = store.selectedFlockId

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = margin

                func newPageIfNeeded(_ needed: CGFloat) {
                    if y + needed > pageRect.height - margin { ctx.beginPage(); y = margin }
                }
                func draw(_ text: String, size: CGFloat, weight: UIFont.Weight, color: UIColor, spacingAfter: CGFloat = 6) {
                    newPageIfNeeded(size + spacingAfter)
                    let attrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: size, weight: weight),
                        .foregroundColor: color
                    ]
                    let str = NSAttributedString(string: text, attributes: attrs)
                    str.draw(in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: size + 6))
                    y += size + spacingAfter
                }
                func row(_ label: String, _ value: String) {
                    newPageIfNeeded(20)
                    let la: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 12, weight: .regular), .foregroundColor: UIColor(hexString: "#6E5A2E")]
                    let va: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 12, weight: .bold), .foregroundColor: UIColor(hexString: "#3A2E12")]
                    NSAttributedString(string: label, attributes: la).draw(at: CGPoint(x: margin, y: y))
                    let vs = NSAttributedString(string: value, attributes: va)
                    let vw = vs.size().width
                    vs.draw(at: CGPoint(x: pageRect.width - margin - vw, y: y))
                    y += 20
                }
                func divider() {
                    newPageIfNeeded(14)
                    let path = UIBezierPath()
                    path.move(to: CGPoint(x: margin, y: y))
                    path.addLine(to: CGPoint(x: pageRect.width - margin, y: y))
                    UIColor(hexString: "#E6D8BC").setStroke()
                    path.lineWidth = 1; path.stroke()
                    y += 14
                }

                // Header band
                UIColor(hexString: "#D99A36").setFill()
                UIBezierPath(roundedRect: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 6), cornerRadius: 3).fill()
                y += 18
                draw("Guinea Patrol", size: 26, weight: .heavy, color: UIColor(hexString: "#3A2E12"))
                draw("Season report · \(period) · \(Date().shortLabel)", size: 12, weight: .regular, color: UIColor(hexString: "#6E5A2E"), spacingAfter: 14)
                draw("Flock: \(store.selectedFlock?.name ?? "—")", size: 14, weight: .semibold, color: UIColor(hexString: "#3A2E12"))
                if let f = store.selectedFlock {
                    row("Adults / Keets", "\(f.adults) / \(f.keets)")
                    row("Goal", f.goal.rawValue)
                    row("Status", f.status.rawValue)
                }
                divider()

                if sections.0 {
                    draw("Patrol & Coverage", size: 16, weight: .bold, color: UIColor(hexString: "#6E7E8C"))
                    row("Zones patrolled", "\(Int(store.coveragePercent(for: fid)))%")
                    row("Avg pest reduction", String(format: "%.1f points", store.avgPestReduction(for: fid)))
                    row("Worst zone", store.worstZone(for: fid)?.name ?? "—")
                    row("Coverage logs", "\(store.coverage.filter { fid == nil || $0.flockId == fid }.count)")
                    divider()
                }
                if sections.1 {
                    draw("Keets & Brooding", size: 16, weight: .bold, color: UIColor(hexString: "#D99A36"))
                    row("Keets in care", "\(store.keetCount(for: fid))")
                    row("Brooding records", "\(store.brooding.filter { fid == nil || $0.flockId == fid }.count)")
                    row("Health records", "\(store.health.filter { fid == nil || $0.flockId == fid }.count)")
                    divider()
                }
                if sections.2 {
                    draw("Alarms & Predators", size: 16, weight: .bold, color: UIColor(hexString: "#EE8A3A"))
                    row("Guard alarms", "\(store.alarmCount(for: fid))")
                    row("Predator alerts", "\(store.predators.filter { fid == nil || $0.flockId == fid }.count)")
                    divider()
                }
                if sections.3 {
                    draw("Eggs & Season", size: 16, weight: .bold, color: UIColor(hexString: "#8A8A3C"))
                    row("Eggs collected", "\(store.eggsCollected(for: fid))")
                    row("Egg logs", "\(store.eggs.filter { fid == nil || $0.flockId == fid }.count)")
                    divider()
                }
                if sections.4 {
                    draw("Cost & Benefit", size: 16, weight: .bold, color: UIColor(hexString: "#5FA84A"))
                    row("Net benefit", "\(settings.currencySymbol)\(Int(store.netBenefit(for: fid)))")
                    divider()
                }
                if !notes.isEmpty {
                    draw("Notes", size: 16, weight: .bold, color: UIColor(hexString: "#3A2E12"))
                    draw(notes, size: 12, weight: .regular, color: UIColor(hexString: "#6E5A2E"), spacingAfter: 10)
                }
                draw("Generated locally by Guinea Patrol — estimates only.", size: 10, weight: .regular, color: UIColor(hexString: "#A89464"), spacingAfter: 4)
            }
            return url
        } catch {
            return nil
        }
    }
}
