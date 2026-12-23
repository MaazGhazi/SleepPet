import SwiftUI

struct SettingsPage: View {
    var store: PetStore
    @State private var name = ""

    var body: some View {
        List {
            Section("Name") {
                TextField("Name", text: $name)
                    .onSubmit {
                        store.rename(name)
                        name = store.pet.name
                    }
            }
            Section("Sleep goal") {
                Stepper(value: Binding(get: { store.pet.goalHours }, set: { store.setGoal($0) }),
                        in: 5...11, step: 0.5) {
                    Text("\(store.pet.goalHours.formatted()) h")
                }
            }
            #if DEBUG
            Section {
                Button("Try a night") { Task { await store.demoNight() } }
                if store.demoPet != nil {
                    Button("Back to my pet", role: .cancel) { store.endDemo() }
                }
            } header: {
                Text("Demo")
            } footer: {
                Text("Uses a pretend pet. Yours isn't changed.")
            }
            #endif
        }
        .onAppear { name = store.pet.name }
    }
}
