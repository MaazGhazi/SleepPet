import SwiftUI

@main
struct PhoneApp: App {
    @State private var store = PhoneStore()
    @State private var friends = FriendsStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            HomeView(store: store, friends: friends)
                .fontDesign(.rounded)
                .tint(Cozy.plum)
                .preferredColorScheme(.light)
                .onChange(of: scenePhase, initial: true) { _, phase in
                    if phase == .active { friends.update(with: store.pet) }
                }
                .onChange(of: store.updated) { friends.update(with: store.pet) }
        }
    }
}
