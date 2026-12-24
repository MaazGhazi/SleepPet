import Foundation
import Observation

/// Shows the watch's pet on the iPhone. The watch stays in charge; this copy is only for looking at.
@MainActor
@Observable
final class PhoneStore {
    private(set) var pet: Pet?
    private(set) var updated: Date?

    @ObservationIgnored private let sync = PetSync()

    init() {
        #if DEBUG
        // Tools/phone.py uses this to photograph the app with pretend data. Nothing is saved.
        if let nights = ProcessInfo.processInfo.environment["DOZY_SAMPLE_NIGHTS"].flatMap(Int.init) {
            pet = .sample(nights: nights)
            updated = .now
            return
        }
        #endif
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: "pet") {
            pet = try? JSONDecoder().decode(Pet.self, from: data)
            updated = defaults.object(forKey: "updated") as? Date
        }
        sync.start { [weak self] in self?.receive($0) }
    }

    private func receive(_ data: Data) {
        let defaults = UserDefaults.standard
        // The last copy is handed over again at every launch.
        guard data != defaults.data(forKey: "pet"),
              let newPet = try? JSONDecoder().decode(Pet.self, from: data) else { return }
        pet = newPet
        updated = .now
        defaults.set(data, forKey: "pet")
        defaults.set(updated, forKey: "updated")
    }
}
