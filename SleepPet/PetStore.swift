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
    private var demoAsleep = false
    @ObservationIgnored private let sync = PetSync()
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
        sync.start()
        save()
    }

    var shown: Pet { demoPet ?? pet }

    var lastNight: Night? {
        if let demoPet { return demoPet.nights.max { $0.key < $1.key }?.value }
        return pet.lastNight(now: .now, calendar: .current)
    }

    var isBedtime: Bool {
        if demoPet != nil { return demoAsleep }
        let hour = Calendar.current.component(.hour, from: .now)
        return hour >= 22 || hour < 6
    }

    var tucked: Bool { demoPet != nil ? demoAsleep : (pet.tuckedUntil ?? .distantPast) > .now }

    func toggleBlanket() {
        if demoPet != nil { demoAsleep.toggle(); return }
        pet.tuckedUntil = tucked ? nil : Calendar.current.nextDate(after: .now,
            matching: DateComponents(hour: 6, minute: 0), matchingPolicy: .nextTime)
        save()
    }

    var mood: PetMood { tucked ? .asleep : PetMood(lastNight: lastNight) }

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
        if let end = pet.tuckedUntil, end <= .now { pet.tuckedUntil = nil; save() }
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
        sync.send(data)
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
        demoAsleep = false
        demoPet = demo
        withAnimation { page = .pet }
        await celebrate()
    }

    #if DEBUG
    /// Tools/screenshots.sh uses these variables to open the app at a given age and screen.
    private func applyScreenshotSettings() {
        let environment = ProcessInfo.processInfo.environment
        // Tools/phone.py replaces the simulator's pet with this one to test syncing.
        if let count = environment["DOZY_SEED_NIGHTS"].flatMap(Int.init) { pet = .sample(nights: count) }
        guard let count = environment["DOZY_DEMO_NIGHTS"].flatMap(Int.init) else { return }
        var demo = Pet(adopted: .now, calendar: .current)
        addDemoNights(count, to: &demo)
        demo.seenGrowth = demo.growth
        demoPet = demo
        switch environment["DOZY_PAGE"] {
        case "night": page = .night
        case "settings": page = .settings
        case "asleep": demoAsleep = true
        default: page = .pet
        }
        if environment["DOZY_TOUR"] != nil { Task { await tour() } }
    }

    private func addDemoNights(_ count: Int, to demo: inout Pet) {
        let calendar = Calendar.current
        for _ in 0..<count {
            let day = calendar.date(byAdding: .day, value: demoNights, to: .now) ?? .now
            demoNights += 1
            let night = Night(asleep: 7.2 * 3600, deep: 1.1 * 3600, rem: 1.5 * 3600)
            demo.record([SleepMath.plainKey(for: day, calendar: calendar): night])
        }
    }

    /// Plays the whole life of a pretend pet. Tools/walkthrough.sh films it.
    private func tour() async {
        var marks = ""
        func mark(_ name: String) {
            marks += "\(Date.now.timeIntervalSince1970) \(name)\n"
            try? marks.write(to: .documentsDirectory.appending(path: "tour.txt"), atomically: true, encoding: .utf8)
        }
        func hold(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }

        await hold(2)
        mark("start")
        await hold(4)
        for (name, nights) in [("night1", 1), ("night2", 1), ("kid", 4), ("teen", 8), ("grown", 14)] {
            mark("sleep-\(name)")
            withAnimation { demoAsleep = true }
            await hold(3)
            mark("wake-\(name)")
            guard var demo = demoPet else { return }
            addDemoNights(nights, to: &demo)
            withAnimation {
                demoAsleep = false
                demoPet = demo
            }
            await celebrate()
            await hold(1)
        }
        mark("night-page")
        withAnimation { page = .night }
        await hold(5)
        mark("settings-page")
        withAnimation { page = .settings }
        await hold(5)
        mark("finish")
        withAnimation { page = .pet }
        await hold(4)
        mark("end")
    }
    #endif

    func endDemo() {
        page = .pet
        demoPet = nil
        demoAsleep = false
        demoNights = 0
        gained = nil
    }
}
