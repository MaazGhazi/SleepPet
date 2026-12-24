import SwiftUI

@main
struct PhoneApp: App {
    @State private var store = PhoneStore()

    var body: some Scene {
        WindowGroup {
            HomeView(store: store)
                .fontDesign(.rounded)
                .tint(Cozy.plum)
                .preferredColorScheme(.light)
        }
    }
}
