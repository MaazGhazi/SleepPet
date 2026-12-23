import Foundation

/// One stretch of sleep, already translated from HealthKit.
struct SleepSegment {
    enum Kind { case deep, rem, light, unspecified }
    var kind: Kind
    var start: Date
    var end: Date
}

/// Everything slept in one "sleep day", in seconds.
struct Night: Codable, Equatable {
    var asleep: TimeInterval
    var deep: TimeInterval
    var rem: TimeInterval
    /// Growth earned, 0...100. Fixed when recorded, so changing the goal never rewrites history.
    var score = 0

    /// Up to 75 points for reaching the goal and 25 for deep + REM sleep.
    /// Without stage data, time asleep counts for everything.
    /// Sleeping past the goal earns nothing extra.
    func scored(goalHours: Double) -> Night {
        let goal = max(goalHours, 1) * 3600
        let time = min(asleep / goal, 1)
        let restorative = deep + rem
        let points: Double
        if restorative > 0 {
            points = 75 * time + 25 * min(restorative / (goal * 0.35), 1)
        } else {
            points = 100 * time
        }
        var copy = self
        copy.score = Int(points.rounded())
        return copy
    }
}

enum SleepMath {
    /// Sleep days run from 6 pm to 6 pm and are named after the morning you wake up.
    static func dayKey(for wake: Date, calendar: Calendar) -> String {
        plainKey(for: wake.addingTimeInterval(6 * 3600), calendar: calendar)
    }

    static func plainKey(for date: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func nights(from segments: [SleepSegment], calendar: Calendar) -> [String: Night] {
        Dictionary(grouping: segments.filter { $0.end > $0.start }) {
            dayKey(for: $0.end, calendar: calendar)
        }.mapValues { group in
            let asleep = covered(group)
            let deep = min(covered(group.filter { $0.kind == .deep }), asleep)
            let rem = min(covered(group.filter { $0.kind == .rem }), asleep - deep)
            return Night(asleep: asleep, deep: deep, rem: rem)
        }
    }

    /// Total time covered, counting overlaps once (several apps can log the same night).
    static func covered(_ segments: [SleepSegment]) -> TimeInterval {
        var total: TimeInterval = 0
        var reached = Date.distantPast
        for s in segments.sorted(by: { $0.start < $1.start }) where s.end > reached {
            total += s.end.timeIntervalSince(max(s.start, reached))
            reached = s.end
        }
        return total
    }
}
