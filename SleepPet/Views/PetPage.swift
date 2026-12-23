import SwiftUI

struct PetPage: View {
    var store: PetStore
    @State private var breathing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let growth = store.shown.seenGrowth
        let stage = PetStage(growth: growth)
        let progress = stage.progress(growth: growth)

        VStack(spacing: 4) {
            PetView(stage: stage, mood: store.mood, progress: progress)
                .id(stage)
                .transition(.scale.combined(with: .opacity))
                .scaleEffect(0.82 + 0.18 * progress, anchor: .bottom)
                .scaleEffect(x: 1, y: breathing ? 1.03 : 1, anchor: .bottom)
                .overlay(alignment: .topTrailing) {
                    if store.mood == .asleep {
                        Image(systemName: "zzz").foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement()
                .accessibilityLabel("\(store.shown.name), \(stage.title)")

            Text(message(stage: stage))
                .font(.footnote)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.8)

            ProgressView(value: progress)
                .tint(Color(hex: PetArt.fur))
                .accessibilityLabel("Growth to next stage")
        }
        .padding(.horizontal, 6)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) { breathing = true }
        }
    }

    private func message(stage: PetStage) -> String {
        let name = store.shown.name
        if let gained = store.gained { return "\(name) grew +\(gained) while you slept!" }
        if let problem = store.problem { return problem }
        switch store.mood {
        case .asleep: return "Shh, \(name) is growing. Sleep well."
        case .waiting: return "Wear your watch to bed and \(name) will grow."
        case .radiant: return stage == .egg ? "Something is moving in there…" : "\(name) feels amazing!"
        case .happy: return stage == .egg ? "The egg feels warm." : "\(name) slept well."
        case .drowsy: return stage == .egg ? "The egg is resting." : "\(name) is taking it easy today."
        }
    }
}
