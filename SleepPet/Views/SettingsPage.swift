import SwiftUI

struct SettingsPage: View {
    var store: PetStore
    @State private var name = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 7) {
                Text("Pet name").font(.caption)
                TextField("Name", text: $name)
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.center)
                    .onSubmit { store.rename(name); name = store.pet.name }
                    .frame(maxWidth: .infinity, minHeight: 38)
                    .background(.white.opacity(0.8), in: Capsule())
                Text("Sleep goal").font(.caption)
                HStack(spacing: 2) {
                    adjust(-0.5)
                    Text("\(store.pet.goalHours.formatted()) h").bold()
                        .frame(maxWidth: .infinity).minimumScaleFactor(0.7)
                    adjust(0.5)
                }
                #if DEBUG
                Button("Try a night") { Task { await store.demoNight() } }
                    .buttonStyle(.plain).frame(maxWidth: .infinity, minHeight: 40)
                    .background(Cozy.lilac, in: Capsule())
                if store.demoPet != nil {
                    Button("Back to my pet") { store.endDemo() }.buttonStyle(.plain)
                }
                Text("Practice with a pretend pet.").font(.caption2).foregroundStyle(Cozy.plum)
                #endif
            }
            .padding(8).foregroundStyle(Cozy.ink)
        }
        .onAppear { name = store.pet.name }
    }

    private func adjust(_ delta: Double) -> some View {
        let next = store.pet.goalHours + delta
        return Button { store.setGoal(next) } label: {
            Image(systemName: delta < 0 ? "minus" : "plus")
                .frame(width: 40, height: 40).background(Cozy.lilac, in: Circle())
        }
        .buttonStyle(.plain).disabled(!(5...11).contains(next))
        .accessibilityLabel(delta < 0 ? "Reduce by half an hour" : "Add half an hour")
    }
}
