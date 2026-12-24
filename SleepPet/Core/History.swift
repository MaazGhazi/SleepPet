import Foundation

struct HistoryDay: Identifiable, Equatable {
    /// Start of the day the user woke up.
    var date: Date
    var night: Night?
    var id: Date { date }
}

extension Pet {
    /// The last `count` days ending today, oldest first. Days without sleep data have no night.
    func history(days count: Int, now: Date, calendar: Calendar) -> [HistoryDay] {
        let today = calendar.startOfDay(for: now)
        return (0..<count).reversed().compactMap { back in
            guard let date = calendar.date(byAdding: .day, value: -back, to: today) else { return nil }
            return HistoryDay(date: date, night: nights[SleepMath.plainKey(for: date, calendar: calendar)])
        }
    }
}

extension [HistoryDay] {
    /// Average over the nights that were recorded, so a missed night doesn't count as zero sleep.
    var averageAsleep: TimeInterval? {
        let recorded = compactMap(\.night)
        guard !recorded.isEmpty else { return nil }
        return recorded.reduce(0) { $0 + $1.asleep } / Double(recorded.count)
    }
}

#if DEBUG
extension Pet {
    /// A pretend pet with varied nights up to today, for screenshots and the sync test.
    static func sample(nights count: Int, now: Date = .now, calendar: Calendar = .current) -> Pet {
        let start = calendar.date(byAdding: .day, value: -count, to: now) ?? now
        var pet = Pet(adopted: start, calendar: calendar)
        let hours = [7.2, 6.4, 8.1, 7.7, 5.3, 8.4, 6.9]
        for back in 0..<count where back != 3 { // one missed night
            guard let day = calendar.date(byAdding: .day, value: -back, to: now) else { continue }
            let asleep = hours[back % hours.count] * 3600
            pet.record([SleepMath.plainKey(for: day, calendar: calendar):
                            Night(asleep: asleep, deep: asleep * 0.15, rem: asleep * 0.21)])
        }
        pet.seenGrowth = pet.growth
        return pet
    }
}
#endif
