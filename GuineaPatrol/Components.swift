//
//  Components.swift
//  GuineaPatrol
//
//  Reusable UI: buttons, cards, form fields, illustrations (guinea fowl /
//  egg / tick), image picker, share sheet, signature pad and mini charts.
//  iOS 14 compatible — only SF Symbols available in iOS 14 are used.
//

import SwiftUI
import UIKit

// MARK: - Button style

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

enum GPButtonKind { case primary, action, clean, danger, secondary, ghost }

struct GPButton: View {
    let title: String
    var icon: String? = nil
    var kind: GPButtonKind = .primary
    var fullWidth: Bool = true
    let action: () -> Void

    private var bg: AnyView {
        switch kind {
        case .primary:   return AnyView(GP.primaryGradient)
        case .action:    return AnyView(GP.actionGradient)
        case .clean:     return AnyView(GP.clean)
        case .danger:    return AnyView(GP.danger)
        case .secondary: return AnyView(GP.bg3)
        case .ghost:     return AnyView(Color.clear)
        }
    }
    private var fg: Color {
        switch kind {
        case .primary:   return GP.onPrimary
        case .action:    return GP.onAction
        case .clean, .danger: return .white
        case .secondary: return GP.textPrimary
        case .ghost:     return GP.primaryActive
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon).font(.system(size: 15, weight: .bold)) }
                Text(title).font(.system(size: 16, weight: .bold))
            }
            .foregroundColor(fg)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .background(bg)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(kind == .ghost ? GP.primary.opacity(0.5) : Color.clear, lineWidth: 1.5)
            )
            .shadow(color: kind == .ghost || kind == .secondary ? .clear : GP.softShadow,
                    radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Card

struct GPCard<Content: View>: View {
    var padding: CGFloat = 16
    let content: Content
    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }
    var body: some View {
        content
            .padding(padding)
            .background(GP.card)
            .cornerRadius(18)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(GP.cardBorder, lineWidth: 1))
            .shadow(color: GP.softShadow, radius: 10, x: 0, y: 5)
    }
}

// MARK: - Screen scaffold

struct GPScreen<Content: View>: View {
    var spacing: CGFloat = 16
    let content: Content
    init(spacing: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }
    var body: some View {
        ZStack {
            GP.bgGradient.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: spacing) {
                    content
                }
                .padding(16)
                .padding(.bottom, 28)
            }
        }
    }
}

// MARK: - Headers & labels

struct SectionLabel: View {
    let text: String
    var icon: String? = nil
    init(_ text: String, icon: String? = nil) { self.text = text; self.icon = icon }
    var body: some View {
        HStack(spacing: 6) {
            if let icon = icon {
                Image(systemName: icon).font(.system(size: 12, weight: .bold)).foregroundColor(GP.primaryActive)
            }
            Text(text.uppercased())
                .font(.system(size: 12, weight: .heavy))
                .tracking(0.8)
                .foregroundColor(GP.textSecondary)
        }
    }
}

struct ScreenIntro: View {
    let title: String
    let subtitle: String
    var icon: String
    var tint: Color = GP.primary
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(tint.opacity(0.16))
                    .frame(width: 52, height: 52)
                Image(systemName: icon).font(.system(size: 22, weight: .bold)).foregroundColor(tint)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 20, weight: .heavy)).foregroundColor(GP.textPrimary)
                Text(subtitle).font(.system(size: 13)).foregroundColor(GP.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
    }
}

// MARK: - Form fields

struct FieldLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.system(size: 13, weight: .bold)).foregroundColor(GP.textSecondary)
    }
}

extension View {
    func gpFieldStyle() -> some View {
        self.padding(.horizontal, 14).padding(.vertical, 12)
            .background(GP.bg2)
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(GP.cardBorder, lineWidth: 1))
    }
}

struct GPTextField: View {
    let title: String
    var placeholder: String = ""
    @Binding var text: String
    var icon: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            FieldLabel(title)
            HStack(spacing: 10) {
                if let icon = icon {
                    Image(systemName: icon).font(.system(size: 14)).foregroundColor(GP.textMuted)
                }
                TextField(placeholder, text: $text)
                    .font(.system(size: 16))
                    .foregroundColor(GP.textPrimary)
            }
            .gpFieldStyle()
        }
    }
}

struct GPNotesField: View {
    let title: String
    @Binding var text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            FieldLabel(title)
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("Add a note…").font(.system(size: 15)).foregroundColor(GP.textMuted)
                        .padding(.horizontal, 14).padding(.vertical, 14)
                }
                TextEditor(text: $text)
                    .frame(minHeight: 92)
                    .font(.system(size: 15))
                    .foregroundColor(GP.textPrimary)
                    .padding(.horizontal, 9).padding(.vertical, 6)
                    .background(Color.clear)
            }
            .background(GP.bg2)
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(GP.cardBorder, lineWidth: 1))
        }
    }
}

/// Numeric field (Int or Double) backed by a Double binding.
struct GPNumberField: View {
    let title: String
    @Binding var value: Double
    var unit: String = ""
    var isInt: Bool = false
    @State private var text: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            FieldLabel(title)
            HStack {
                TextField("0", text: $text)
                    .keyboardType(isInt ? .numberPad : .decimalPad)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(GP.textPrimary)
                    .onChange(of: text) { t in
                        let cleaned = t.replacingOccurrences(of: ",", with: ".")
                        if let v = Double(cleaned) { value = v }
                        else if cleaned.isEmpty { value = 0 }
                    }
                if !unit.isEmpty {
                    Text(unit).font(.system(size: 14, weight: .semibold)).foregroundColor(GP.textMuted)
                }
            }
            .gpFieldStyle()
        }
        .onAppear {
            text = isInt ? String(Int(value)) : Self.trim(value)
        }
    }
    static func trim(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
    }
}

struct GPStepperRow: View {
    let title: String
    @Binding var value: Int
    var range: ClosedRange<Int> = 0...999
    var icon: String? = nil
    var body: some View {
        HStack {
            if let icon = icon {
                Image(systemName: icon).foregroundColor(GP.primaryActive).frame(width: 22)
            }
            Text(title).font(.system(size: 15, weight: .semibold)).foregroundColor(GP.textPrimary)
            Spacer()
            HStack(spacing: 0) {
                stepButton("minus") { if value > range.lowerBound { value -= 1 } }
                Text("\(value)").font(.system(size: 16, weight: .heavy)).foregroundColor(GP.textPrimary)
                    .frame(minWidth: 42)
                stepButton("plus") { if value < range.upperBound { value += 1 } }
            }
            .background(GP.bg2).cornerRadius(10)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(GP.cardBorder, lineWidth: 1))
        }
    }
    private func stepButton(_ symbol: String, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            Image(systemName: symbol).font(.system(size: 13, weight: .bold))
                .foregroundColor(GP.primaryActive).frame(width: 38, height: 38)
        }
        .buttonStyle(PressableStyle())
    }
}

struct GPSliderRow: View {
    let title: String
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...5
    var step: Double = 1
    var unit: String = ""
    var tint: Color = GP.primary
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                FieldLabel(title)
                Spacer()
                Text(GPNumberField.trim(value) + (unit.isEmpty ? "" : " \(unit)"))
                    .font(.system(size: 14, weight: .heavy)).foregroundColor(tint)
            }
            Slider(value: $value, in: range, step: step)
                .accentColor(tint)
        }
    }
}

struct GPToggleRow: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    @Binding var isOn: Bool
    var tint: Color = GP.clean
    var body: some View {
        HStack(spacing: 12) {
            if let icon = icon {
                Image(systemName: icon).font(.system(size: 16)).foregroundColor(tint).frame(width: 24)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15, weight: .semibold)).foregroundColor(GP.textPrimary)
                if let subtitle = subtitle {
                    Text(subtitle).font(.system(size: 12)).foregroundColor(GP.textMuted)
                }
            }
            Spacer()
            Toggle("", isOn: $isOn).labelsHidden().toggleStyle(SwitchToggleStyle(tint: tint))
        }
    }
}

/// Generic chip selector for CaseIterable enums (or any RawRepresentable list).
struct ChipSelector<T: Hashable>: View {
    let options: [T]
    @Binding var selection: T
    let label: (T) -> String
    var icon: ((T) -> String?)? = nil
    var tint: Color = GP.primary
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(options, id: \.self) { opt in
                    let active = opt == selection
                    Button(action: { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selection = opt } }) {
                        HStack(spacing: 6) {
                            if let icon = icon?(opt) {
                                Image(systemName: icon).font(.system(size: 12, weight: .bold))
                            }
                            Text(label(opt)).font(.system(size: 14, weight: .bold))
                        }
                        .foregroundColor(active ? GP.onPrimary : GP.textSecondary)
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .background(active ? tint : GP.bg2)
                        .cornerRadius(11)
                        .overlay(RoundedRectangle(cornerRadius: 11)
                            .stroke(active ? Color.clear : GP.cardBorder, lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(.vertical, 2)
        }
    }
}

// MARK: - Rating dots (severity / pressure / priority)

struct RatingDots: View {
    let value: Int
    var total: Int = 5
    var tint: Color = GP.danger
    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...total, id: \.self) { i in
                Circle()
                    .fill(i <= value ? tint : GP.cardBorder)
                    .frame(width: 9, height: 9)
            }
        }
    }
}

struct StatTile: View {
    let value: String
    let label: String
    var icon: String
    var tint: Color = GP.primary
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).font(.system(size: 18, weight: .bold)).foregroundColor(tint)
            Text(value).font(.system(size: 22, weight: .heavy)).foregroundColor(GP.textPrimary)
                .minimumScaleFactor(0.6).lineLimit(1)
            Text(label).font(.system(size: 11, weight: .semibold)).foregroundColor(GP.textMuted)
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(GP.card)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(GP.cardBorder, lineWidth: 1))
    }
}

struct StatusPill: View {
    let text: String
    var color: Color
    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .heavy))
            .foregroundColor(color)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(color.opacity(0.16))
            .cornerRadius(8)
    }
}

// MARK: - Hub navigation card

struct HubCard: View {
    let title: String
    let subtitle: String
    let icon: String
    var tint: Color = GP.primary
    var badge: String? = nil
    var hot: Bool = false
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14).fill(tint.opacity(0.16)).frame(width: 48, height: 48)
                Image(systemName: icon).font(.system(size: 20, weight: .bold)).foregroundColor(tint)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(title).font(.system(size: 16, weight: .bold)).foregroundColor(GP.textPrimary)
                    if hot { Image(systemName: "flame.fill").font(.system(size: 11)).foregroundColor(GP.action) }
                }
                Text(subtitle).font(.system(size: 12.5)).foregroundColor(GP.textMuted)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if let badge = badge {
                Text(badge).font(.system(size: 13, weight: .heavy)).foregroundColor(tint)
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(tint.opacity(0.14)).cornerRadius(8)
            }
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(GP.textMuted)
        }
        .padding(14)
        .background(GP.card)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(GP.cardBorder, lineWidth: 1))
        .shadow(color: GP.softShadow, radius: 7, x: 0, y: 4)
    }
}

// MARK: - Empty state

struct EmptyState: View {
    let icon: String
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle().fill(GP.primary.opacity(0.12)).frame(width: 80, height: 80)
                Image(systemName: icon).font(.system(size: 32, weight: .bold)).foregroundColor(GP.primary)
            }
            Text(title).font(.system(size: 17, weight: .heavy)).foregroundColor(GP.textPrimary)
            Text(message).font(.system(size: 13)).foregroundColor(GP.textSecondary)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32).padding(.horizontal, 18)
    }
}

// MARK: - Confirmation toast

struct SavedToast: View {
    let text: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").foregroundColor(.white)
            Text(text).font(.system(size: 14, weight: .bold)).foregroundColor(.white)
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .background(GP.clean)
        .cornerRadius(14)
        .shadow(color: GP.softShadow, radius: 10, x: 0, y: 5)
    }
}

// MARK: - Illustrations (drawn from shapes — always render, no SF Symbol gaps)

/// Stylized speckled guinea fowl.
struct GuineaFowl: View {
    var bodyColor: Color = GP.guinea
    var accent: Color = GP.guineaHi
    var crest: Color = GP.primary
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                // body
                Ellipse()
                    .fill(LinearGradient(gradient: Gradient(colors: [accent, bodyColor]),
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 0.74, height: h * 0.58)
                    .offset(x: -w * 0.05, y: h * 0.12)
                // tail
                Path { p in
                    p.move(to: CGPoint(x: w * 0.18, y: h * 0.30))
                    p.addLine(to: CGPoint(x: -w * 0.02, y: h * 0.12))
                    p.addLine(to: CGPoint(x: w * 0.22, y: h * 0.46))
                    p.closeSubpath()
                }.fill(bodyColor)
                // head
                Circle()
                    .fill(bodyColor)
                    .frame(width: w * 0.26, height: w * 0.26)
                    .offset(x: w * 0.30, y: -h * 0.16)
                // bare face patch
                Circle().fill(GP.guineaHi.opacity(0.7))
                    .frame(width: w * 0.10, height: w * 0.10)
                    .offset(x: w * 0.36, y: -h * 0.18)
                // crest / casque
                Capsule().fill(crest)
                    .frame(width: w * 0.05, height: w * 0.10)
                    .offset(x: w * 0.31, y: -h * 0.29)
                // beak
                Path { p in
                    p.move(to: CGPoint(x: w * 0.46, y: h * 0.30))
                    p.addLine(to: CGPoint(x: w * 0.58, y: h * 0.33))
                    p.addLine(to: CGPoint(x: w * 0.46, y: h * 0.37))
                    p.closeSubpath()
                }.fill(crest)
                // eye
                Circle().fill(GP.textPrimary).frame(width: w * 0.04, height: w * 0.04)
                    .offset(x: w * 0.38, y: -h * 0.18)
                // legs
                ForEach(0..<2) { i in
                    Rectangle().fill(crest)
                        .frame(width: w * 0.025, height: h * 0.20)
                        .offset(x: w * (0.02 + Double(i) * 0.16), y: h * 0.42)
                }
                // speckles
                ForEach(0..<14, id: \.self) { i in
                    Circle().fill(Color.white.opacity(0.85))
                        .frame(width: w * 0.035, height: w * 0.035)
                        .offset(x: w * (CGFloat((i % 5)) * 0.12 - 0.18),
                                y: h * (CGFloat((i / 5)) * 0.13 + 0.02))
                }
                .mask(
                    Ellipse().frame(width: w * 0.74, height: h * 0.58).offset(x: -w * 0.05, y: h * 0.12)
                )
            }
        }
    }
}

struct EggShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                   control1: CGPoint(x: rect.minX - w * 0.05, y: h * 0.42),
                   control2: CGPoint(x: rect.minX + w * 0.12, y: rect.maxY))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                   control1: CGPoint(x: rect.maxX - w * 0.12, y: rect.maxY),
                   control2: CGPoint(x: rect.maxX + w * 0.05, y: h * 0.42))
        return p
    }
}

/// Simple tick / bug glyph drawn from shapes (used as the pest marker).
struct TickGlyph: View {
    var color: Color = GP.danger
    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                Ellipse().fill(color).frame(width: s * 0.6, height: s * 0.8)
                ForEach(0..<6) { i in
                    Capsule().fill(color)
                        .frame(width: s * 0.06, height: s * 0.34)
                        .offset(y: -s * 0.1)
                        .rotationEffect(.degrees(Double(i) * 30 - 75))
                        .offset(x: i < 3 ? -s * 0.22 : s * 0.22)
                }
                Circle().fill(color).frame(width: s * 0.26, height: s * 0.26).offset(y: -s * 0.42)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

// MARK: - Progress ring

struct ProgressRing: View {
    var progress: Double      // 0...1
    var tint: Color = GP.clean
    var lineWidth: CGFloat = 10
    var label: String
    var caption: String
    var body: some View {
        ZStack {
            Circle().stroke(GP.bg3, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(progress, 0), 1)))
                .stroke(AngularGradient(gradient: Gradient(colors: [tint.opacity(0.6), tint]),
                                        center: .center),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
            VStack(spacing: 1) {
                Text(label).font(.system(size: 22, weight: .heavy)).foregroundColor(GP.textPrimary)
                Text(caption).font(.system(size: 10, weight: .semibold)).foregroundColor(GP.textMuted)
            }
        }
    }
}

// MARK: - Mini bar chart

struct MiniBarChart: View {
    let values: [Double]
    let labels: [String]
    var tint: Color = GP.guinea
    var body: some View {
        let maxV = max(values.max() ?? 1, 1)
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(0..<values.count, id: \.self) { i in
                VStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 5)
                        .fill(LinearGradient(gradient: Gradient(colors: [tint.opacity(0.6), tint]),
                                             startPoint: .top, endPoint: .bottom))
                        .frame(height: max(6, CGFloat(values[i] / maxV) * 90))
                    Text(labels[safe: i] ?? "")
                        .font(.system(size: 9, weight: .semibold)).foregroundColor(GP.textMuted)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 120)
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// MARK: - Image picker (photo library)

struct ImagePicker: UIViewControllerRepresentable {
    @Environment(\.presentationMode) var presentationMode
    var onPick: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let img = info[.originalImage] as? UIImage { parent.onPick(img) }
            parent.presentationMode.wrappedValue.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

/// A photo "well" that shows the current image and triggers the picker.
struct PhotoWell: View {
    let title: String
    @Binding var data: Data?
    @State private var showPicker = false
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            FieldLabel(title)
            Button(action: { showPicker = true }) {
                ZStack {
                    if let data = data, let ui = UIImage(data: data) {
                        Image(uiImage: ui).resizable().scaledToFill()
                            .frame(height: 150).clipped().cornerRadius(12)
                    } else {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(GP.bg2)
                            .frame(height: 110)
                            .overlay(
                                VStack(spacing: 6) {
                                    Image(systemName: "photo.on.rectangle").font(.system(size: 24)).foregroundColor(GP.primary)
                                    Text("Add Photo").font(.system(size: 13, weight: .bold)).foregroundColor(GP.textSecondary)
                                }
                            )
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(GP.cardBorder, lineWidth: 1))
                    }
                }
            }
            .buttonStyle(PressableStyle())
            if data != nil {
                Button(action: { data = nil }) {
                    Text("Remove photo").font(.system(size: 12, weight: .semibold)).foregroundColor(GP.danger)
                }
            }
        }
        .sheet(isPresented: $showPicker) {
            ImagePicker { img in
                data = img.jpegData(compressionQuality: 0.5)
            }
        }
    }
}

// MARK: - Share sheet

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Signature pad

struct SignaturePad: View {
    @Binding var strokes: [[CGPointCodable]]
    @State private var current: [CGPoint] = []
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 14).fill(Color.white)
                RoundedRectangle(cornerRadius: 14).stroke(GP.cardBorder, lineWidth: 1)
                // saved strokes
                ForEach(0..<strokes.count, id: \.self) { i in
                    StrokeShape(points: strokes[i].map { $0.cg })
                        .stroke(Color(hex: "#3A2E12"), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }
                // live stroke
                StrokeShape(points: current)
                    .stroke(Color(hex: "#3A2E12"), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                if strokes.isEmpty && current.isEmpty {
                    Text("Sign here").font(.system(size: 14)).foregroundColor(GP.textMuted)
                }
            }
            .frame(height: 150)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in current.append(v.location) }
                    .onEnded { _ in
                        strokes.append(current.map { CGPointCodable($0) })
                        current = []
                    }
            )
            Button(action: { strokes = []; current = [] }) {
                Label("Clear signature", systemImage: "arrow.uturn.backward")
                    .font(.system(size: 12, weight: .semibold)).foregroundColor(GP.danger)
            }
        }
    }
}

struct StrokeShape: Shape {
    let points: [CGPoint]
    func path(in rect: CGRect) -> Path {
        var p = Path()
        guard let first = points.first else { return p }
        p.move(to: first)
        for pt in points.dropFirst() { p.addLine(to: pt) }
        return p
    }
}

// MARK: - Date helpers

extension Date {
    var shortLabel: String {
        let f = DateFormatter(); f.dateFormat = "d MMM yyyy"; return f.string(from: self)
    }
    var timeLabel: String {
        let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: self)
    }
    var dayMonth: String {
        let f = DateFormatter(); f.dateFormat = "d MMM"; return f.string(from: self)
    }
}
