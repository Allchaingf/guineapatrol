//
//  Theme.swift
//  GuineaPatrol
//
//  Design system: adaptive color palette, app settings (theme / units /
//  currency / notifications), and shared visual helpers.
//

import SwiftUI
import UIKit

// MARK: - Color from hex

extension UIColor {
    convenience init(hexString: String) {
        var s = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var rgb: UInt64 = 0
        Scanner(string: s).scanHexInt64(&rgb)
        let r = CGFloat((rgb & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((rgb & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(rgb & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}

extension Color {
    init(hex: String) { self.init(UIColor(hexString: hex)) }

    /// A color that automatically resolves between a light and dark variant.
    static func adaptive(_ light: String, _ dark: String) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hexString: dark) : UIColor(hexString: light)
        })
    }
}

// MARK: - Palette (Guinea Patrol — warm beige / amber / speckled accent)

enum GP {
    // Surfaces (adapt for dark mode)
    static let bg          = Color.adaptive("#FAF4E8", "#17130D")
    static let bg2         = Color.adaptive("#F2E7D2", "#201B12")
    static let bg3         = Color.adaptive("#E9DBC0", "#2A2417")
    static let card        = Color.adaptive("#FFFFFF", "#241F16")
    static let cardHover    = Color.adaptive("#FAF4E8", "#2C2519")
    static let cardBorder   = Color.adaptive("#E6D8BC", "#3B3326")
    static let divider      = Color.adaptive("#EEE1C8", "#332C20")

    // Brand accents (kept vivid in both modes)
    static let primary      = Color(hex: "#D99A36")   // warm amber
    static let primaryActive = Color(hex: "#BB7F1F")
    static let primaryHi    = Color(hex: "#F0BD60")
    static let guinea       = Color(hex: "#6E7E8C")   // speckled blue-grey
    static let guineaHi     = Color(hex: "#97A6B2")
    static let olive        = Color(hex: "#8A8A3C")
    static let action       = Color(hex: "#EE8A3A")   // orange
    static let actionHi     = Color(hex: "#F8AE66")
    static let clean        = Color(hex: "#5FA84A")   // green / normal
    static let danger       = Color(hex: "#E5484D")   // red / pest / alarm
    static let warn         = Color(hex: "#F5B400")   // attention

    // Text
    static let textPrimary   = Color.adaptive("#3A2E12", "#F4EAD6")
    static let textSecondary = Color.adaptive("#6E5A2E", "#C9B78E")
    static let textMuted     = Color.adaptive("#A89464", "#8C7E5E")

    // On-button text
    static let onPrimary = Color(hex: "#3A2806")
    static let onAction  = Color(hex: "#3A1F08")

    // Glows / shadows
    static let amberGlow = Color(hex: "#D99A36").opacity(0.22)
    static let speckGlow = Color(hex: "#6E7E8C").opacity(0.20)
    static let softShadow = Color(hex: "#785A1E").opacity(0.12)

    // Gradients
    static var primaryGradient: LinearGradient {
        LinearGradient(gradient: Gradient(colors: [primaryHi, primary, primaryActive]),
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var actionGradient: LinearGradient {
        LinearGradient(gradient: Gradient(colors: [actionHi, action]),
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var bgGradient: LinearGradient {
        LinearGradient(gradient: Gradient(colors: [bg, bg2]),
                       startPoint: .top, endPoint: .bottom)
    }
}

// MARK: - Theme mode

enum ThemeMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.fill"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.stars.fill"
        }
    }
    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

enum MeasureUnit: String, CaseIterable, Identifiable {
    case metric, imperial
    var id: String { rawValue }
    var label: String { self == .metric ? "Metric (m, m²)" : "Imperial (ft, ft²)" }
    var length: String { self == .metric ? "m" : "ft" }
    var area: String { self == .metric ? "m²" : "ft²" }
}

// MARK: - App-wide settings (persisted)

final class AppSettings: ObservableObject {
    @Published var themeMode: ThemeMode {
        didSet { store(themeMode.rawValue, "gp.themeMode") }
    }
    @Published var units: MeasureUnit {
        didSet { store(units.rawValue, "gp.units") }
    }
    @Published var currencyCode: String {
        didSet { store(currencyCode, "gp.currency") }
    }
    @Published var notificationsEnabled: Bool {
        didSet { UserDefaults.standard.set(notificationsEnabled, forKey: "gp.notif") }
    }
    @Published var hapticsEnabled: Bool {
        didSet { UserDefaults.standard.set(hapticsEnabled, forKey: "gp.haptics") }
    }
    @Published var reminderHour: Int {
        didSet { UserDefaults.standard.set(reminderHour, forKey: "gp.remHour") }
    }

    static let currencyOptions = ["USD", "EUR", "GBP", "CAD", "AUD", "PLN", "UAH"]
    static let currencySymbols: [String: String] = [
        "USD": "$", "EUR": "€", "GBP": "£", "CAD": "$", "AUD": "$", "PLN": "zł", "UAH": "₴"
    ]

    var currencySymbol: String { AppSettings.currencySymbols[currencyCode] ?? "$" }

    init() {
        let d = UserDefaults.standard
        themeMode = ThemeMode(rawValue: d.string(forKey: "gp.themeMode") ?? "") ?? .system
        units = MeasureUnit(rawValue: d.string(forKey: "gp.units") ?? "") ?? .metric
        currencyCode = d.string(forKey: "gp.currency") ?? "USD"
        notificationsEnabled = d.object(forKey: "gp.notif") as? Bool ?? true
        hapticsEnabled = d.object(forKey: "gp.haptics") as? Bool ?? true
        reminderHour = d.object(forKey: "gp.remHour") as? Int ?? 18
    }

    private func store(_ value: String, _ key: String) {
        UserDefaults.standard.set(value, forKey: key)
    }

    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard hapticsEnabled else { return }
        let g = UIImpactFeedbackGenerator(style: style)
        g.impactOccurred()
    }

    func notify() { objectWillChange.send() }
}
