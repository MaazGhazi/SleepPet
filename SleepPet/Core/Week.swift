import Foundation

extension Pet {
    /// Growth earned in a contest running from `start` for `duration` seconds.
    /// Every night counts in exactly one contest: the one running at noon on the day the user woke up.
    func points(from start: Date, duration: TimeInterval, calendar: Calendar) -> Int {
        let end = start.addingTimeInterval(duration)
        var total = 0
        var day = calendar.startOfDay(for: start)
        while day < end {
            if let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day), noon >= start, noon < end {
                total += nights[SleepMath.plainKey(for: day, calendar: calendar)]?.score ?? 0
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return total
    }
}
