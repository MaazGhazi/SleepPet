import SwiftUI

@main
struct SleepPetApp: App {
    @State private var store = PetStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            TabView(selection: $store.page) {
                PetPage(store: store).containerBackground(Cozy.backdrop, for: .tabView).tag(PetStore.Page.pet)
                NightPage(store: store).containerBackground(Cozy.backdrop, for: .tabView).tag(PetStore.Page.night)
                SettingsPage(store: store).containerBackground(Cozy.backdrop, for: .tabView).tag(PetStore.Page.settings)
            }
            .tabViewStyle(.verticalPage)
            .background(Cozy.paper.ignoresSafeArea())
            .environment(\.colorScheme, .light)
            .fontDesign(.rounded)
            .tint(Cozy.plum)
            .onChange(of: scenePhase, initial: true) { _, phase in
                guard phase == .active else { return }
                Task { await store.refresh() }
            }
        }
    }
}
