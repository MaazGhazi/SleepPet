import SwiftUI

struct FriendsCard: View {
    var store: FriendsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Friends").font(.title2.bold())
                Spacer()
                if store.joined {
                    Menu {
                        Button("Add friends", systemImage: "person.badge.plus") { store.addFriends() }
                        Button("Leave", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                            store.leave()
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle").font(.title3)
                    }
                    .accessibilityLabel("Friends options")
                }
            }
            if store.joined { contest } else { invitation }
        }
        .modifier(Card())
    }

    private var invitation: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("See whose pet grows most each week. Dozy shares your Game Center name and weekly points, never your sleep times.")
            Button { store.join() } label: {
                Text("Join with Game Center").bold().foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 34)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
        }
    }

    @ViewBuilder private var contest: some View {
        if let ends = store.ends, ends > .now {
            Text("This week ends \(ends.formatted(.dateTime.weekday(.wide).hour().minute()))")
                .foregroundStyle(Cozy.plum)
        }
        if let problem = store.problem {
            Text(problem).foregroundStyle(Cozy.plum)
        } else if store.players.isEmpty {
            if store.isLoading {
                ProgressView().frame(maxWidth: .infinity)
            } else {
                Text("No points yet this week. Sleep well tonight!").foregroundStyle(Cozy.plum)
            }
        }
        VStack(spacing: 0) {
            ForEach(store.players) { player in
                HStack(spacing: 12) {
                    Text("\(rank(player))").foregroundStyle(Cozy.plum).frame(minWidth: 20)
                    Text(player.name).bold(player.isMe).lineLimit(1)
                    Spacer()
                    Text("\(player.points)").bold()
                }
                .monospacedDigit()
                .padding(12)
                .background(player.isMe ? Cozy.lilac : .clear, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(player.name), place \(rank(player)), \(player.points) points")
            }
        }
        if store.problem == nil, !store.players.contains(where: { !$0.isMe }) {
            Button("Add friends", systemImage: "person.badge.plus") { store.addFriends() }
        }
    }

    /// Players with the same points share a place.
    private func rank(_ player: FriendsStore.Player) -> Int {
        store.players.filter { $0.points > player.points }.count + 1
    }
}
