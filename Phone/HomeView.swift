import SwiftUI

struct HomeView: View {
    var store: PhoneStore
    var friends: FriendsStore

    var body: some View {
        ScrollView {
            if let pet = store.pet {
                VStack(spacing: 16) {
                    PetCard(pet: pet)
                    FriendsCard(store: friends)
                    HistoryCard(pet: pet)
                    if let updated = store.updated {
                        Text("Updated from your watch \(updated.formatted(date: .abbreviated, time: .shortened))")
                            .font(.footnote)
                            .foregroundStyle(Cozy.plum)
                    }
                }
                .padding()
            } else {
                VStack(spacing: 12) {
                    PetView(growth: 0, mood: .asleep).frame(height: 170)
                    Text("Waiting for your pet").font(.title2.bold())
                    Text("Open Dozy on your Apple Watch and your pet will appear here.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Cozy.plum)
                }
                .padding(32)
                .containerRelativeFrame(.vertical)
            }
        }
        .defaultScrollAnchor(startsAtEnd ? .bottom : .top)
        .foregroundStyle(Cozy.ink)
        .frame(maxWidth: .infinity)
        .background(Cozy.paper.ignoresSafeArea())
        // Reaches up behind the clock, so scrolled text doesn't show through it.
        .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: 0).background(Cozy.paper) }
    }

    /// Tools/phone.py uses this to photograph the end of the page.
    private var startsAtEnd: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["DOZY_SCROLL_TO_END"] != nil
        #else
        false
        #endif
    }
}

private struct PetCard: View {
    var pet: Pet

    var body: some View {
        let growth = pet.seenGrowth
        let stage = PetStage(growth: growth)
        let night = pet.lastNight(now: .now, calendar: .current)
        let asleep = (pet.tuckedUntil ?? .distantPast) > .now

        VStack(spacing: 10) {
            PetView(growth: growth, mood: asleep ? .asleep : PetMood(lastNight: night))
                .frame(height: 170)
                .accessibilityHidden(true)
            Text(pet.name).font(.largeTitle.bold())
            Text("\(stage.title) · \(pet.nights.count) \(pet.nights.count == 1 ? "night" : "nights")")
                .foregroundStyle(Cozy.plum)
            if let next = stage.next {
                ProgressView(value: stage.progress(growth: growth))
                    .accessibilityLabel("Growth toward \(next.title)")
                Text("\(next.threshold - growth) points to \(next.title)")
                    .font(.footnote)
                    .foregroundStyle(Cozy.plum)
            }
        }
        .modifier(Card())
    }
}

struct Card: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 24))
    }
}
