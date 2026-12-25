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
        let growth = store.shown.seenGrowth
        let asleep = store.tucked
        let cheering = !asleep && (reacting || store.gained != nil)
        let symbol: String? = reacting ? "heart.fill" : asleep ? "zzz" : store.gained != nil ? "sparkles" : nil
        // Young ears go straight up when cheering, so then the symbol floats beside an arm instead.
        let earsUp = cheering && growth < PetStage.teen.threshold
        let spot = earsUp ? UnitPoint(x: 0.9, y: 0.6) : UnitPoint(x: 0.8, y: 0.12)
        VStack(spacing: 2) {
            Text(store.shown.name)
                .font(.system(.subheadline, design: .rounded).weight(.medium)).lineLimit(1).minimumScaleFactor(0.7)
            Button {
                cuddles += 1
                reacting = true
                WKInterfaceDevice.current().play(.click)
            } label: {
                PetView(growth: growth, mood: asleep ? .asleep : cheering ? .radiant : store.mood, cheering: cheering)
                    .rotationEffect(.degrees(reacting && !reduced ? (cuddles.isMultiple(of: 2) ? -3 : 3) : 0))
                    .offset(y: reacting && !reduced ? -2 : 0)
                    .phaseAnimator([false, true]) { pet, inhale in
                        pet.scaleEffect(x: 1, y: inhale && !reduced ? 1.018 : 1, anchor: .bottom)
                    } animation: { _ in .easeInOut(duration: 3.0) }
                    .overlay {
                        GeometryReader { frame in
                            if let symbol {
                                Image(systemName: symbol)
                                    .foregroundStyle(reacting ? Color(hex: 0xB97384) : Cozy.plum)
                                    .position(x: frame.size.width * spot.x, y: frame.size.height * spot.y)
                                    .id("\(symbol) \(cuddles)")
                                    .transition(reduced ? .opacity : .scale(scale: 0, anchor: spot).combined(with: .opacity))
                            }
                        }
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Pet \(store.shown.name)")
            .accessibilityValue(asleep ? "Asleep" : PetStage(growth: growth).title)
            .animation(reduced ? nil : .spring(duration: 0.65, bounce: 0.35), value: reacting)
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
        // The button sits in the curve at the bottom of the screen, which leaves the most room for the pet.
        .padding(.bottom, 10)
        .ignoresSafeArea(edges: .bottom)
    }
}
