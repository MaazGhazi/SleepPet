import Foundation
import HealthKit
import Observation
import SwiftUI
import WatchKit

@MainActor
@Observable
final class PetStore {
    private(set) var pet: Pet
    /// A throwaway pet for trying the app without real sleep data. Never saved.
    private(set) var demoPet: Pet?
    /// Growth being celebrated right now.
    private(set) var gained: Int?
    private(set) var problem: String?
    var page = Page.pet

    enum Page { case pet, night, settings }

    @ObservationIgnored private var isRefreshing = false
    @ObservationIgnored private var demoNights = 0
    private static let saveKey = "pet"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.saveKey),
           let saved = try? JSONDecoder().decode(Pet.self, from: data) {
            pet = saved
        } else {
            pet = Pet(adopted: .now, calendar: .current)
        }
        #if DEBUG
        applyScreenshotSettings()
        #endif
    }

    var shown: Pet { demoPet ?? pet }

    var lastNight: Night? {
        if let demoPet { return demoPet.nights.max { $0.key < $1.key }?.value }
        return pet.lastNight(now: .now, calendar: .current)
    }

    var isBedtime: Bool {
        let hour = Calendar.current.component(.hour, from: .now)
        return demoPet == nil && (hour >= 22 || hour < 6)
    }

    var mood: PetMood { isBedtime ? .asleep : PetMood(lastNight: lastNight) }

    func rename(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        pet.name = String(trimmed.prefix(16))
        save()
    }

    func setGoal(_ hours: Double) {
        pet.goalHours = hours
        save()
    }

    func refresh() async {
        guard !isRefreshing, demoPet == nil else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        guard HKHealthStore.isHealthDataAvailable() else {
            problem = "Health data isn't available on this device."
            return
        }
        do {
            let reader = SleepReader()
            try await reader.requestAccess()
            let segments = try await reader.recentSegments()
            pet.record(SleepMath.nights(from: segments, calendar: .current))
            save()
            problem = nil
        } catch {
            problem = "Couldn't read your sleep. Unlock your watch and open the app again."
            return
        }
        // Keep the surprise for the morning if the app is opened overnight.
        if !isBedtime { await celebrate() }
    }

    /// Lets the pet visibly grow by whatever was earned since the last look.
    private func celebrate() async {
        let isDemo = demoPet != nil
        let growth = shown.growth
        guard growth > shown.seenGrowth else { return }
        try? await Task.sleep(for: .seconds(0.8))
        guard isDemo == (demoPet != nil), growth > shown.seenGrowth else { return }

        withAnimation(.spring(duration: 1, bounce: 0.5)) {
            gained = growth - shown.seenGrowth
            if isDemo { demoPet?.seenGrowth = growth } else { pet.seenGrowth = growth }
        }
        save()
        WKInterfaceDevice.current().play(.success)
        try? await Task.sleep(for: .seconds(4))
        withAnimation { gained = nil }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(pet) else { return }
        UserDefaults.standard.set(data, forKey: Self.saveKey)
    }

    // MARK: Demo

    func demoNight() async {
        let calendar = Calendar.current
        var demo = demoPet ?? Pet(adopted: .now, calendar: calendar)
        let day = calendar.date(byAdding: .day, value: demoNights, to: .now) ?? .now
        demoNights += 1
        let hours = Double.random(in: 5.5...8.5)
        let night = Night(asleep: hours * 3600, deep: hours * 3600 * 0.15, rem: hours * 3600 * 0.22)
        demo.record([SleepMath.plainKey(for: day, calendar: calendar): night])
        demoPet = demo
        withAnimation { page = .pet }
        await celebrate()
    }

    #if DEBUG
    /// Tools/screenshots.sh uses these variables to open the app at a given age and screen.
    private func applyScreenshotSettings() {
        let environment = ProcessInfo.processInfo.environment
        guard let count = environment["DOZY_DEMO_NIGHTS"].flatMap(Int.init) else { return }
        let calendar = Calendar.current
        var demo = Pet(adopted: .now, calendar: calendar)
        for offset in 0..<count {
            let day = calendar.date(byAdding: .day, value: offset, to: .now) ?? .now
            let night = Night(asleep: 7.2 * 3600, deep: 1.1 * 3600, rem: 1.5 * 3600)
            demo.record([SleepMath.plainKey(for: day, calendar: calendar): night])
        }
        demo.seenGrowth = demo.growth
        demoNights = count
        demoPet = demo
        switch environment["DOZY_PAGE"] {
        case "night": page = .night
        case "settings": page = .settings
        default: page = .pet
        }
    }
    #endif

    func endDemo() {
        demoPet = nil
        demoNights = 0
        gained = nil
    }
}
