//
//  Models.swift
//  GuineaPatrol
//
//  All Codable data models + supporting enums for the guinea-fowl patrol app.
//

import Foundation
import SwiftUI

// MARK: - Shared enums

enum FlockGoal: String, Codable, CaseIterable, Identifiable {
    case tickControl = "Tick/Pest Control"
    case alarmGuard  = "Alarm/Guard"
    case eggsMeat    = "Eggs & Meat"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .tickControl: return "ant.fill"
        case .alarmGuard:  return "bell.fill"
        case .eggsMeat:    return "fork.knife"
        }
    }
    var tint: Color {
        switch self {
        case .tickControl: return GP.clean
        case .alarmGuard:  return GP.guinea
        case .eggsMeat:    return GP.primary
        }
    }
}

enum UseFrequency: String, Codable, CaseIterable, Identifiable {
    case daily = "Daily"
    case weekly = "Weekly"
    case seasonal = "Seasonal"
    var id: String { rawValue }
}

enum FlockSize: String, Codable, CaseIterable, Identifiable {
    case small = "Small Flock"
    case medium = "Medium"
    case large = "Large"
    var id: String { rawValue }
    var defaultAdults: Int { self == .small ? 6 : (self == .medium ? 15 : 30) }
}

enum FlockStatus: String, Codable, CaseIterable, Identifiable {
    case active = "Active"
    case brooding = "Brooding"
    case attention = "Attention"
    case resting = "Resting"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .active: return GP.clean
        case .brooding: return GP.primary
        case .attention: return GP.warn
        case .resting: return GP.guinea
        }
    }
}

enum ZoneType: String, Codable, CaseIterable, Identifiable {
    case garden = "Garden"
    case perimeter = "House Perimeter"
    case orchard = "Orchard/Field"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .garden: return "leaf.fill"
        case .perimeter: return "house.fill"
        case .orchard: return "mappin.circle.fill"
        }
    }
}

enum Priority: Int, Codable, CaseIterable, Identifiable {
    case low = 1, medium = 2, high = 3
    var id: Int { rawValue }
    var label: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        }
    }
    var color: Color {
        switch self {
        case .low: return GP.clean
        case .medium: return GP.warn
        case .high: return GP.danger
        }
    }
}

enum Season: String, Codable, CaseIterable, Identifiable {
    case spring = "Spring", summer = "Summer", autumn = "Autumn", winter = "Winter"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .spring: return "leaf.fill"
        case .summer: return "sun.max.fill"
        case .autumn: return "wind"
        case .winter: return "snowflake"
        }
    }
}

// MARK: - Flock

struct Flock: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var goal: FlockGoal = .tickControl
    var frequency: UseFrequency = .daily
    var adults: Int = 0
    var keets: Int = 0
    var ageWeeks: Int = 0
    var notes: String = ""
    var status: FlockStatus = .active
    var photo: Data? = nil
    var createdAt: Date = Date()

    var total: Int { adults + keets }
}

// MARK: - Patrol

struct PatrolZone: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var name: String
    var type: ZoneType = .garden
    var areaValue: Double = 0
    var pestPressure: Int = 3      // 1...5
    var priority: Priority = .medium
    var coverageOrder: Int = 1
    var patrolled: Bool = false
    var createdAt: Date = Date()
}

struct CoverageLog: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var zoneName: String
    var patrolled: Bool = true
    var beforeLevel: Int = 4       // 0...5 pest pressure
    var afterLevel: Int = 2
    var date: Date = Date()

    var reduction: Int { max(0, beforeLevel - afterLevel) }
}

struct YardMarkup: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var caption: String
    var markType: String = "Pest zone"   // Pest zone / Hidden nest / Roost tree
    var severity: Int = 3                  // 1...5
    var photo: Data? = nil
    var date: Date = Date()
}

struct RoutineEntry: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var outTime: Date = Date()
    var roostTime: Date = Date()
    var roostSpot: String = "Coop"
    var herdInDone: Bool = false
    var date: Date = Date()
}

struct AlarmEvent: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var event: String
    var trigger: String = "Unknown"
    var time: Date = Date()
    var neighbourNote: String = ""
}

struct PredatorAlert: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var sighting: String
    var alarmGiven: Bool = true
    var nightSecured: Bool = false
    var action: String = ""
    var date: Date = Date()
}

// MARK: - Keets / Health

struct BroodingRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var keets: Int = 0
    var brooderTemp: Double = 35      // °C
    var highProtein: Bool = true
    var waterSafe: Bool = true
    var dry: Bool = true
    var note: String = ""
    var date: Date = Date()

    /// Target brooder temp drops ~3°C per week from 35°C; this rates current temp.
    func tempStatus(weekAge: Int) -> (String, Color) {
        let target = max(20.0, 35.0 - Double(weekAge) * 3.0)
        let diff = abs(brooderTemp - target)
        if diff <= 2 { return ("On target (~\(Int(target))°C)", GP.clean) }
        if diff <= 5 { return ("Adjust toward \(Int(target))°C", GP.warn) }
        return ("Off target (\(Int(target))°C)", GP.danger)
    }
}

struct HealthRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var condition: String = "Good"
    var parasites: String = "None"
    var injuries: String = "None"
    var action: String = ""
    var date: Date = Date()
}

struct ChickenMixRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var mixedWithHens: Bool = false
    var bullyingRisk: Int = 2     // 1...5
    var separated: Bool = false
    var notes: String = ""
    var date: Date = Date()
}

// MARK: - Forage / Coop / Eggs / Economics

struct ForageRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var forageQuality: Int = 4    // 1...5
    var supplementFeed: String = "Scratch grain"
    var season: Season = .summer
    var amountGrams: Double = 200
    var date: Date = Date()
}

struct CoopRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var roostHeight: Double = 1.5    // m
    var returnTraining: Int = 3      // 1...5 progress
    var density: Double = 0          // birds per m²
    var resistance: Int = 3          // 1...5 stubbornness
    var date: Date = Date()
}

struct EggRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var season: Season = .summer
    var hiddenNests: Int = 0
    var eggsCollected: Int = 0
    var nestMap: String = ""
    var date: Date = Date()
}

struct CostBenefitRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var feedCost: Double = 0
    var pestReductionPct: Double = 0   // 0...100
    var eggMeatValue: Double = 0
    var date: Date = Date()

    /// Rough monetary value: assign $1.20 per % pest reduction + produce value.
    func netValue() -> Double {
        (pestReductionPct * 1.2) + eggMeatValue - feedCost
    }
}

// MARK: - Reminders

enum ReminderType: String, Codable, CaseIterable, Identifiable {
    case herdIn = "Herd in before dark"
    case checkTicks = "Check zone for ticks"
    case keetWarmth = "Keet warmth check"
    case collectEggs = "Collect eggs from nests"
    case inspect = "Flock health check"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .herdIn: return "moon.stars.fill"
        case .checkTicks: return "ant.fill"
        case .keetWarmth: return "thermometer"
        case .collectEggs: return "fork.knife"
        case .inspect: return "cross.case.fill"
        }
    }
    var body: String {
        switch self {
        case .herdIn: return "Get the guineas into the coop before dark — don't let them roost in trees."
        case .checkTicks: return "Walk a patrol zone and rate tick / pest pressure before and after."
        case .keetWarmth: return "Check the brooder: warm, dry, high-protein feed, shallow safe water."
        case .collectEggs: return "Search the hidden grass nests and collect today's eggs."
        case .inspect: return "Look the flock over for parasites, injuries and condition."
        }
    }
}

enum RepeatRule: String, Codable, CaseIterable, Identifiable {
    case once = "Once", daily = "Daily", weekly = "Weekly"
    var id: String { rawValue }
}

struct ReminderItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var type: ReminderType
    var fireDate: Date
    var scope: String = "All flocks"
    var repeatRule: RepeatRule = .daily
    var enabled: Bool = true
}

// MARK: - Season signoff

struct SignoffRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var flockId: UUID?
    var reviewer: String
    var result: String = "Approved"
    var comment: String = ""
    var signature: [[CGPointCodable]] = []   // strokes
    var date: Date = Date()
}

/// Codable CGPoint for signature persistence.
struct CGPointCodable: Codable, Hashable {
    var x: CGFloat
    var y: CGFloat
    init(_ p: CGPoint) { x = p.x; y = p.y }
    var cg: CGPoint { CGPoint(x: x, y: y) }
}
