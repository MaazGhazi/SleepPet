import Foundation

enum PetStage: Int, CaseIterable {
    case baby, kid, teen, grown

    /// Growth needed to reach this stage. A good night is worth about 80 to 100.
    var threshold: Int { [0, 500, 1200, 2500][rawValue] }
    var title: String { ["Baby", "Kid", "Teen", "Grown-up"][rawValue] }
    var next: PetStage? { PetStage(rawValue: rawValue + 1) }

    init(growth: Int) {
        self = PetStage.allCases.last { growth >= $0.threshold } ?? .baby
    }

    /// 0...1 progress towards the next stage.
    func progress(growth: Int) -> Double {
        guard let next else { return 1 }
        let span = Double(next.threshold - threshold)
        return min(max(Double(growth - threshold) / span, 0), 1)
    }
}

enum PetMood {
    case radiant, happy, drowsy, waiting, asleep

    init(lastNight: Night?) {
        switch lastNight?.score {
        case .none: self = .waiting
        case .some(85...): self = .radiant
        case .some(55...): self = .happy
        default: self = .drowsy
        }
    }
}

/// The saved pet. It never shrinks, gets sick or dies: a bad night only means less growth.
struct Pet: Codable {
    var name = "Dozy"
    var goalHours = 8.0
    var firstDay: String
    var nights: [String: Night] = [:]
    /// Growth the user has already watched happen; the rest is revealed on the next open.
    var seenGrowth = 0
    var tuckedUntil: Date?

    var growth: Int { nights.values.reduce(0) { $0 + $1.score } }

    init(adopted date: Date, calendar: Calendar) {
        firstDay = SleepMath.plainKey(for: date, calendar: calendar)
    }

    /// Safe to call repeatedly with the same nights. A night is only updated when more
    /// sleep shows up for it, so nights that Health has since trimmed keep their growth.
    mutating func record(_ fresh: [String: Night]) {
        for (day, night) in fresh where day >= firstDay && night.asleep > 0 {
            var new = night.scored(goalHours: goalHours)
            if let old = nights[day] {
                let moreSleep = new.asleep > old.asleep
                let moreDetail = new.asleep == old.asleep && new.deep + new.rem > old.deep + old.rem
                guard moreSleep || moreDetail else { continue }
                new.score = max(new.score, old.score)
            }
            nights[day] = new
        }
    }

    /// The night the user woke up from today, if there is one.
    func lastNight(now: Date, calendar: Calendar) -> Night? {
        nights[SleepMath.plainKey(for: now, calendar: calendar)]
    }
}
