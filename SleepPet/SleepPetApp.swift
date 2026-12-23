import SwiftUI

@main
struct SleepPetApp: App {
    @State private var store = PetStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            TabView(selection: $store.page) {
                PetPage(store: store).tag(PetStore.Page.pet)
                NightPage(store: store).tag(PetStore.Page.night)
                SettingsPage(store: store).tag(PetStore.Page.settings)
            }
            .tabViewStyle(.verticalPage)
            .onChange(of: scenePhase, initial: true) { _, phase in
                guard phase == .active else { return }
                Task { await store.refresh() }
            }
        }
    }
}
