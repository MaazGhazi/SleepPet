import SwiftUI
import WatchKit

enum Cozy {
    static let paper = Color(hex: 0xEEE6DC)
    static let ink = Color(hex: 0x42334C)
    static let plum = Color(hex: 0x655871)
    static let lilac = Color(hex: 0xDDD4E5)
    /// Paper with a plum band at the top, because watchOS always draws the clock in white.
    static let backdrop = LinearGradient(stops: [.init(color: plum, location: 0.15),
                                                 .init(color: paper, location: 0.22)],
                                         startPoint: .top, endPoint: .bottom)
}

struct PetPage: View {
    var store: PetStore
    @State private var cuddles = 0
    @State private var reacting = false
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let stage = PetStage(growth: store.shown.seenGrowth)
        let progress = stage.progress(growth: store.shown.seenGrowth)
        let asleep = store.tucked
        VStack(spacing: 2) {
            Text(store.shown.name)
                .font(.system(.subheadline, design: .rounded).weight(.medium)).lineLimit(1).minimumScaleFactor(0.7)
            Button {
                cuddles += 1
                reacting = true
                WKInterfaceDevice.current().play(.click)
            } label: {
                ZStack {
                    PetView(stage: stage, mood: asleep ? .asleep : reacting || store.gained != nil ? .radiant : store.mood, progress: progress)
                        .scaleEffect(stage == .baby ? 1.24 : 1.12)
                        .rotationEffect(.degrees(reacting && !reduced ? (cuddles.isMultiple(of: 2) ? -3 : 3) : 0))
                        .offset(y: reacting && !reduced ? -2 : 0)
                        .phaseAnimator([false, true]) { pet, inhale in
                            pet.scaleEffect(x: 1, y: inhale && !reduced ? 1.018 : 1, anchor: .bottom)
                        } animation: { _ in .easeInOut(duration: 3.0) }
                    if asleep {
                        GeometryReader { g in
                            let h = g.size.height
                            ZStack(alignment: .top) {
                                Capsule().fill(Color(hex: 0x9E91D7))
                                Capsule().fill(Cozy.lilac).frame(height: 7)
                                Image(systemName: "moon.fill").font(.caption2).foregroundStyle(Cozy.paper).padding(.top, 8)
                            }
                            .frame(width: h * 1.1, height: h * 0.31)
                            .position(x: g.size.width / 2, y: h * 0.85)
                        }
                        .transition(reduced ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    }
                    if reacting || asleep || store.gained != nil {
                        Image(systemName: reacting ? "heart.fill" : asleep ? "zzz" : "sparkles")
                            .foregroundStyle(reacting ? Color(hex: 0xB97384) : Cozy.plum)
                            .id(cuddles)
                            .transition(reduced ? .opacity : .scale.combined(with: .opacity))
                            .offset(x: 45, y: -22)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Pet \(store.shown.name)")
            .accessibilityValue(asleep ? "Asleep" : stage.title)
            .animation(reduced ? nil : .spring(duration: 0.65, bounce: 0.12), value: reacting)
            .task(id: cuddles) {
                guard reacting else { return }
                do { try await Task.sleep(for: .seconds(1.4)) } catch { return }
                reacting = false
            }
            Text(reacting ? (asleep ? "Sleepy snuggles" : "That feels lovely") :
                    asleep ? "Sweet dreams" : store.gained.map { "+\($0) growth" } ??
                    (store.demoPet != nil ? "Demo · Tap to pet" : "Tap to pet"))
                .font(.caption).foregroundStyle(Cozy.plum).lineLimit(1)
            Button {
                reacting = false
                withAnimation(reduced ? nil : .easeInOut(duration: 0.4)) { store.toggleBlanket() }
                WKInterfaceDevice.current().play(.click)
            } label: {
                Label(asleep ? "Wake up" : "Tuck in", systemImage: asleep ? "sun.max.fill" : "moon.fill")
                    .font(.subheadline.weight(.medium)).frame(maxWidth: .infinity, minHeight: 40)
                    .background(Cozy.lilac, in: Capsule())
            }
            .buttonStyle(.plain).padding(.horizontal, 22)
        }
        .foregroundStyle(Cozy.ink)
        .padding(.bottom, 4)
    }
}
