//
//  DataStore.swift
//  GuineaPatrol
//
//  Central ObservableObject persisting all records to a JSON file in
//  Documents, plus a UNUserNotificationCenter manager for local reminders.
//

import Foundation
import SwiftUI
import UserNotifications

// MARK: - Persisted snapshot

private struct StoreSnapshot: Codable {
    var flocks: [Flock] = []
    var zones: [PatrolZone] = []
    var coverage: [CoverageLog] = []
    var markups: [YardMarkup] = []
    var routines: [RoutineEntry] = []
    var alarms: [AlarmEvent] = []
    var brooding: [BroodingRecord] = []
    var health: [HealthRecord] = []
    var chickenMix: [ChickenMixRecord] = []
    var forage: [ForageRecord] = []
    var coop: [CoopRecord] = []
    var eggs: [EggRecord] = []
    var costs: [CostBenefitRecord] = []
    var predators: [PredatorAlert] = []
    var reminders: [ReminderItem] = []
    var signoffs: [SignoffRecord] = []
    var selectedFlockId: UUID?
}

// MARK: - DataStore

final class DataStore: ObservableObject {
    @Published var flocks: [Flock] = []
    @Published var zones: [PatrolZone] = []
    @Published var coverage: [CoverageLog] = []
    @Published var markups: [YardMarkup] = []
    @Published var routines: [RoutineEntry] = []
    @Published var alarms: [AlarmEvent] = []
    @Published var brooding: [BroodingRecord] = []
    @Published var health: [HealthRecord] = []
    @Published var chickenMix: [ChickenMixRecord] = []
    @Published var forage: [ForageRecord] = []
    @Published var coop: [CoopRecord] = []
    @Published var eggs: [EggRecord] = []
    @Published var costs: [CostBenefitRecord] = []
    @Published var predators: [PredatorAlert] = []
    @Published var reminders: [ReminderItem] = []
    @Published var signoffs: [SignoffRecord] = []
    @Published var selectedFlockId: UUID?

    private var loaded = false

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("guineapatrol_store.json")
    }

    init() { load() }

    // MARK: Selection

    var selectedFlock: Flock? {
        if let id = selectedFlockId { return flocks.first { $0.id == id } }
        return flocks.first
    }

    func select(_ flock: Flock) {
        selectedFlockId = flock.id
        persist()
    }

    // MARK: Persistence

    func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let snap = try? JSONDecoder().decode(StoreSnapshot.self, from: data) else {
            loaded = true
            return
        }
        flocks = snap.flocks
        zones = snap.zones
        coverage = snap.coverage
        markups = snap.markups
        routines = snap.routines
        alarms = snap.alarms
        brooding = snap.brooding
        health = snap.health
        chickenMix = snap.chickenMix
        forage = snap.forage
        coop = snap.coop
        eggs = snap.eggs
        costs = snap.costs
        predators = snap.predators
        reminders = snap.reminders
        signoffs = snap.signoffs
        selectedFlockId = snap.selectedFlockId
        loaded = true
    }

    func persist() {
        guard loaded else { return }
        var snap = StoreSnapshot()
        snap.flocks = flocks
        snap.zones = zones
        snap.coverage = coverage
        snap.markups = markups
        snap.routines = routines
        snap.alarms = alarms
        snap.brooding = brooding
        snap.health = health
        snap.chickenMix = chickenMix
        snap.forage = forage
        snap.coop = coop
        snap.eggs = eggs
        snap.costs = costs
        snap.predators = predators
        snap.reminders = reminders
        snap.signoffs = signoffs
        snap.selectedFlockId = selectedFlockId
        if let data = try? JSONEncoder().encode(snap) {
            try? data.write(to: fileURL, options: .atomic)
        }
        objectWillChange.send()
    }

    // MARK: Flock CRUD

    func addFlock(_ flock: Flock) {
        flocks.append(flock)
        if selectedFlockId == nil { selectedFlockId = flock.id }
        persist()
    }
    func updateFlock(_ flock: Flock) {
        if let i = flocks.firstIndex(where: { $0.id == flock.id }) { flocks[i] = flock }
        persist()
    }
    func deleteFlock(_ flock: Flock) {
        flocks.removeAll { $0.id == flock.id }
        if selectedFlockId == flock.id { selectedFlockId = flocks.first?.id }
        persist()
    }

    // MARK: Generic helpers (per-collection add/update/delete)

    func zonesFor(_ flockId: UUID?) -> [PatrolZone] {
        zones.filter { flockId == nil || $0.flockId == flockId }
            .sorted { $0.coverageOrder < $1.coverageOrder }
    }

    // MARK: Analytics

    func coveragePercent(for flockId: UUID?) -> Double {
        let z = zones.filter { flockId == nil || $0.flockId == flockId }
        guard !z.isEmpty else { return 0 }
        let done = z.filter { $0.patrolled }.count
        return Double(done) / Double(z.count) * 100.0
    }

    func avgPestReduction(for flockId: UUID?) -> Double {
        let logs = coverage.filter { flockId == nil || $0.flockId == flockId }
        guard !logs.isEmpty else { return 0 }
        let total = logs.reduce(0.0) { $0 + Double($1.reduction) }
        return total / Double(logs.count)
    }

    func worstZone(for flockId: UUID?) -> PatrolZone? {
        zones.filter { flockId == nil || $0.flockId == flockId }
            .max { ($0.pestPressure, $0.priority.rawValue) < ($1.pestPressure, $1.priority.rawValue) }
    }

    func keetCount(for flockId: UUID?) -> Int {
        flocks.filter { flockId == nil || $0.id == flockId }.reduce(0) { $0 + $1.keets }
    }

    func alarmCount(for flockId: UUID?) -> Int {
        alarms.filter { flockId == nil || $0.flockId == flockId }.count
    }

    func eggsCollected(for flockId: UUID?) -> Int {
        eggs.filter { flockId == nil || $0.flockId == flockId }.reduce(0) { $0 + $1.eggsCollected }
    }

    func netBenefit(for flockId: UUID?) -> Double {
        costs.filter { flockId == nil || $0.flockId == flockId }.reduce(0) { $0 + $1.netValue() }
    }

    /// Flock "health %" used on dashboards — coverage + pest reduction + securing.
    func flockHealth(for flockId: UUID?) -> Double {
        let cov = coveragePercent(for: flockId)            // 0...100
        let red = min(100, avgPestReduction(for: flockId) / 5.0 * 100) // 0...100
        let nightSecured = predators.filter { flockId == nil || $0.flockId == flockId }
        let secScore = nightSecured.isEmpty ? 70.0 :
            Double(nightSecured.filter { $0.nightSecured }.count) / Double(nightSecured.count) * 100
        return (cov * 0.4 + red * 0.35 + secScore * 0.25)
    }

    // MARK: Sample data (used by onboarding "Use Sample")

    func loadSample() {
        var f = Flock(name: "Backyard Patrol", goal: .tickControl, frequency: .daily,
                      adults: 14, keets: 6, ageWeeks: 3, notes: "Speckled flock, tick season patrol.",
                      status: .active)
        addFlock(f)
        select(f)

        let z1 = PatrolZone(flockId: f.id, name: "Veg Garden", type: .garden, areaValue: 80,
                            pestPressure: 5, priority: .high, coverageOrder: 1, patrolled: true)
        let z2 = PatrolZone(flockId: f.id, name: "House Edge", type: .perimeter, areaValue: 60,
                            pestPressure: 3, priority: .medium, coverageOrder: 2, patrolled: true)
        let z3 = PatrolZone(flockId: f.id, name: "Orchard", type: .orchard, areaValue: 200,
                            pestPressure: 4, priority: .high, coverageOrder: 3, patrolled: false)
        zones.append(contentsOf: [z1, z2, z3])

        coverage.append(CoverageLog(flockId: f.id, zoneName: "Veg Garden", patrolled: true, beforeLevel: 5, afterLevel: 1))
        coverage.append(CoverageLog(flockId: f.id, zoneName: "House Edge", patrolled: true, beforeLevel: 3, afterLevel: 1))

        markups.append(YardMarkup(flockId: f.id, caption: "Heavy tick patch by compost", markType: "Pest zone", severity: 5))
        markups.append(YardMarkup(flockId: f.id, caption: "Hidden nest under fern", markType: "Hidden nest", severity: 2))

        brooding.append(BroodingRecord(flockId: f.id, keets: 6, brooderTemp: 32, highProtein: true, waterSafe: true, dry: true, note: "Week 3 keets, lowered lamp."))
        alarms.append(AlarmEvent(flockId: f.id, event: "Hawk overhead", trigger: "Aerial predator", neighbourNote: "Brief loud call, daytime."))
        predators.append(PredatorAlert(flockId: f.id, sighting: "Fox at dusk", alarmGiven: true, nightSecured: true, action: "Closed coop early."))
        forage.append(ForageRecord(flockId: f.id, forageQuality: 4, supplementFeed: "Scratch grain", season: .summer, amountGrams: 180))
        coop.append(CoopRecord(flockId: f.id, roostHeight: 1.8, returnTraining: 4, density: 0.25, resistance: 3))
        eggs.append(EggRecord(flockId: f.id, season: .summer, hiddenNests: 2, eggsCollected: 9, nestMap: "Fern, fence corner"))
        costs.append(CostBenefitRecord(flockId: f.id, feedCost: 18, pestReductionPct: 70, eggMeatValue: 12))
        health.append(HealthRecord(flockId: f.id, condition: "Active & alert", parasites: "None seen", injuries: "None", action: "Routine watch"))

        f.status = .active
        updateFlock(f)
        persist()
    }
}

// MARK: - Notification manager

final class NotificationManager: ObservableObject {
    @Published var authorized = false

    static let shared = NotificationManager()

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.authorized = granted
                completion?(granted)
            }
        }
    }

    func refreshAuthorization() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorized = (settings.authorizationStatus == .authorized
                                   || settings.authorizationStatus == .provisional)
            }
        }
    }

    func schedule(_ reminder: ReminderItem) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [reminder.id.uuidString])
        guard reminder.enabled else { return }

        let content = UNMutableNotificationContent()
        content.title = reminder.type.rawValue
        content.body = reminder.type.body + (reminder.scope.isEmpty ? "" : " • \(reminder.scope)")
        content.sound = .default

        let cal = Calendar.current
        let comps: DateComponents
        let repeats: Bool
        switch reminder.repeatRule {
        case .once:
            comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.fireDate)
            repeats = false
        case .daily:
            comps = cal.dateComponents([.hour, .minute], from: reminder.fireDate)
            repeats = true
        case .weekly:
            comps = cal.dateComponents([.weekday, .hour, .minute], from: reminder.fireDate)
            repeats = true
        }
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: repeats)
        let req = UNNotificationRequest(identifier: reminder.id.uuidString, content: content, trigger: trigger)
        center.add(req, withCompletionHandler: nil)
    }

    func cancel(_ reminder: ReminderItem) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [reminder.id.uuidString])
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    func rescheduleAll(_ reminders: [ReminderItem]) {
        cancelAll()
        for r in reminders { schedule(r) }
    }
}
