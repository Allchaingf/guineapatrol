//
//  LaunchView.swift
//  GuineaPatrol
//
//  Thematic splash: a small flock of guineas "patrols" across the yard map,
//  and red pest dots wink out to clean green behind them.
//  Three animated layers (bg glow + patrol sweep + logo entrance), all driven
//  by @State flags and reset in .onDisappear so nothing leaks into the app.
//

import SwiftUI

struct LaunchView: View {
    var onFinished: () -> Void

    @State private var isVisible = false
    @State private var bgIn = false
    @State private var glowPulse = false
    @State private var sweep: CGFloat = 0          // 0 → 1 patrol pass
    @State private var birdsX: CGFloat = -0.22
    @State private var logoIn = false
    @State private var exiting = false
    @State private var coordinator: Timer?

    // Fixed pest-dot layout (relative coords) — deterministic, no randomness.
    private let dots: [CGPoint] = [
        CGPoint(x: 0.18, y: 0.30), CGPoint(x: 0.34, y: 0.55), CGPoint(x: 0.50, y: 0.22),
        CGPoint(x: 0.62, y: 0.62), CGPoint(x: 0.74, y: 0.38), CGPoint(x: 0.86, y: 0.58),
        CGPoint(x: 0.28, y: 0.74), CGPoint(x: 0.56, y: 0.80), CGPoint(x: 0.80, y: 0.78)
    ]

    var body: some View {
        ZStack {
            // ---- Layer 1: background gradient + warm glow pulse ----
            GP.bgGradient.ignoresSafeArea()
            RadialGradient(gradient: Gradient(colors: [GP.primary.opacity(glowPulse ? 0.30 : 0.14), .clear]),
                           center: .center, startRadius: 10, endRadius: glowPulse ? 360 : 240)
                .ignoresSafeArea()
                .scaleEffect(bgIn ? 1 : 0.6)
                .opacity(bgIn ? 1 : 0)

            VStack(spacing: 30) {
                Spacer()

                // ---- Layer 2: yard map with patrol sweep ----
                GeometryReader { geo in
                    let w = geo.size.width, h = geo.size.height
                    ZStack(alignment: .topLeading) {
                        RoundedRectangle(cornerRadius: 22)
                            .fill(GP.bg2)
                            .overlay(RoundedRectangle(cornerRadius: 22).stroke(GP.cardBorder, lineWidth: 1.5))

                        // grid lines (zones)
                        ForEach(1..<4) { i in
                            Rectangle().fill(GP.cardBorder.opacity(0.6))
                                .frame(width: 1).offset(x: w * CGFloat(i) / 4)
                        }
                        ForEach(1..<3) { i in
                            Rectangle().fill(GP.cardBorder.opacity(0.6))
                                .frame(height: 1).offset(y: h * CGFloat(i) / 3)
                        }

                        // cleared green wash trailing the sweep
                        RoundedRectangle(cornerRadius: 18)
                            .fill(GP.clean.opacity(0.18))
                            .frame(width: max(0, w * sweep))
                            .padding(3)

                        // pest dots
                        ForEach(0..<dots.count, id: \.self) { i in
                            let d = dots[i]
                            let cleared = sweep > d.x
                            ZStack {
                                if cleared {
                                    Circle().fill(GP.clean)
                                        .frame(width: 13, height: 13)
                                        .overlay(Image(systemName: "checkmark")
                                            .font(.system(size: 7, weight: .black)).foregroundColor(.white))
                                } else {
                                    TickGlyph(color: GP.danger).frame(width: 16, height: 16)
                                }
                            }
                            .scaleEffect(cleared ? 0.9 : 1)
                            .position(x: w * d.x, y: h * d.y)
                            .animation(.spring(response: 0.4, dampingFraction: 0.6), value: cleared)
                        }

                        // sweep line
                        Rectangle()
                            .fill(LinearGradient(gradient: Gradient(colors: [GP.primary.opacity(0), GP.primary]),
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(width: 3)
                            .offset(x: w * sweep)
                            .opacity(sweep > 0 && sweep < 1 ? 1 : 0)

                        // the flock walking the patrol line
                        HStack(spacing: 2) {
                            ForEach(0..<3) { i in
                                GuineaFowl()
                                    .frame(width: 34, height: 34)
                                    .offset(y: glowPulse ? -2 : 2)
                                    .opacity(0.95 - Double(i) * 0.18)
                            }
                        }
                        .position(x: w * birdsX, y: h * 0.5)
                    }
                }
                .frame(height: 200)
                .padding(.horizontal, 34)
                .opacity(bgIn ? 1 : 0)

                Spacer()

                // ---- Layer 3: logo + title entrance ----
                VStack(spacing: 14) {
                    ZStack {
                        Circle().fill(GP.primary.opacity(0.16)).frame(width: 116, height: 116)
                        Circle().stroke(GP.primary.opacity(0.4), lineWidth: 2).frame(width: 116, height: 116)
                        GuineaFowl().frame(width: 88, height: 88)
                    }
                    .scaleEffect(logoIn ? (exiting ? 1.5 : 1) : 0.4)
                    .opacity(logoIn ? (exiting ? 0 : 1) : 0)

                    VStack(spacing: 6) {
                        Text("Guinea Patrol")
                            .font(.system(size: 32, weight: .heavy))
                            .foregroundColor(GP.textPrimary)
                        Text("Let the guineas patrol the pests.")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(GP.textSecondary)
                    }
                    .opacity(logoIn ? (exiting ? 0 : 1) : 0)
                    .offset(y: logoIn ? 0 : 18)
                }

                Spacer()
            }
            .opacity(exiting ? 0 : 1)
        }
        .onAppear { start() }
        .onDisappear { stop() }
    }

    private func start() {
        isVisible = true
        withAnimation(.easeOut(duration: 0.6)) { bgIn = true }
        withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { glowPulse = true }
        withAnimation(.easeInOut(duration: 1.5).delay(0.5)) {
            sweep = 1
            birdsX = 1.18
        }
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(1.5)) { logoIn = true }

        // Single coordinator timer drives the staged exit.
        coordinator = Timer.scheduledTimer(withTimeInterval: 2.45, repeats: false) { _ in
            guard isVisible else { return }
            withAnimation(.easeIn(duration: 0.45)) { exiting = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { onFinished() }
        }
    }

    private func stop() {
        isVisible = false
        coordinator?.invalidate()
        coordinator = nil
        // reset every animated flag so loops don't leak into the main app
        bgIn = false
        glowPulse = false
        sweep = 0
        birdsX = -0.22
        logoIn = false
        exiting = false
    }
}
