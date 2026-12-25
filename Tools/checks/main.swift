// Checks the growth rules and exports the art as SVG. Runs anywhere Swift does; not part of the app.
import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok   " : "FAIL ", what); if !ok { failures += 1 } }
var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "America/New_York")!
func at(_ d: Int, _ h: Int, _ m: Int = 0) -> Date { cal.date(from: DateComponents(year: 2026, month: 3, day: d, hour: h, minute: m))! }
func seg(_ k: SleepSegment.Kind, _ a: Date, _ b: Date) -> SleepSegment { .init(kind: k, start: a, end: b) }

let n1 = SleepMath.nights(from: [seg(.light, at(3, 23), at(4, 3)), seg(.deep, at(4, 3), at(4, 4)), seg(.rem, at(4, 4), at(4, 6)), seg(.unspecified, at(3, 23), at(4, 7))], calendar: cal)
check(n1.count == 1 && n1["2026-03-04"] != nil, "evening and morning belong to the wake-up day")
check(n1["2026-03-04"]!.asleep == 8 * 3600, "overlapping sources count once")
check(n1["2026-03-04"]!.scored(goalHours: 8).score == 100, "full night with stages scores 100")
check(SleepMath.nights(from: [seg(.unspecified, at(7, 23), at(8, 7))], calendar: cal)["2026-03-08"]!.asleep == 7 * 3600, "clock change night uses real time slept")
check(Night(asleep: 12 * 3600, deep: 0, rem: 0).scored(goalHours: 8).score == 100, "no bonus for oversleeping")
check(Night(asleep: 4 * 3600, deep: 0, rem: 0).scored(goalHours: 8).score == 50, "half a night scores 50 without stages")
check(SleepMath.nights(from: [seg(.deep, at(4, 5), at(4, 4))], calendar: cal).isEmpty, "backwards sample ignored")

var pet = Pet(adopted: at(4, 9), calendar: cal)
pet.record(n1); pet.record(n1)
check(pet.growth == 100, "reading the same night twice grows once")
pet.record(["2026-03-04": Night(asleep: 3600, deep: 0, rem: 0)])
check(pet.growth == 100, "trimmed night never shrinks the pet")
pet.record(["2026-03-03": Night(asleep: 28800, deep: 0, rem: 0)])
check(pet.growth == 100, "nights before adoption don't count")
pet.goalHours = 5; pet.record(n1)
check(pet.growth == 100, "changing the goal doesn't rewrite history")
check(pet.lastNight(now: at(4, 21), calendar: cal) != nil && pet.lastNight(now: at(5, 9), calendar: cal) == nil, "last night means today's wake-up")
var partial = Pet(adopted: at(4, 1), calendar: cal)
partial.record(["2026-03-04": Night(asleep: 7200, deep: 0, rem: 0)]); let early = partial.growth; partial.record(n1)
check(early == 25 && partial.growth == 100, "partial night tops up by morning")
let round = try JSONDecoder().decode(Pet.self, from: JSONEncoder().encode(pet))
check(round.growth == pet.growth && round.nights == pet.nights, "saving and loading keeps the pet")
check(PetStage(growth: 0) == .baby && PetStage(growth: 499) == .baby && PetStage(growth: 500) == .kid && PetStage(growth: 99999) == .grown, "stage thresholds")
check(PetMood(lastNight: nil) == .waiting, "no data means waiting")
var tracked = Pet(adopted: at(2, 9), calendar: cal)
tracked.record(["2026-03-05": Night(asleep: 21600, deep: 0, rem: 0), "2026-03-08": Night(asleep: 28800, deep: 0, rem: 0)])
let week = tracked.history(days: 7, now: at(9, 9), calendar: cal)
check(week.count == 7 && week.first!.date == at(3, 0) && week.last!.date == at(9, 0), "history covers seven days ending today, across a clock change")
check(week[2].night != nil && week[5].night != nil && week.filter { $0.night != nil }.count == 2, "history puts nights on the right days")
check(week.averageAsleep == 25200, "missed nights don't lower the average")
check(Pet(adopted: at(2, 9), calendar: cal).history(days: 7, now: at(9, 9), calendar: cal).averageAsleep == nil, "no average without data")
var racer = Pet(adopted: at(1, 9), calendar: cal)
for d in 1...20 { racer.record([String(format: "2026-03-%02d", d): Night(asleep: 28800, deep: 0, rem: 0)]) }
let weekLength = 7 * 86400.0
check(racer.points(from: at(2, 0), duration: weekLength, calendar: cal) == 700, "a full contest week is worth 700, across a clock change")
let evening = at(9, 20), one = racer.points(from: evening, duration: weekLength, calendar: cal), two = racer.points(from: evening.addingTimeInterval(weekLength), duration: weekLength, calendar: cal)
check(one == 700 && two == 400, "a contest starting in the evening never counts a night twice")
// Nothing may be cut off, at any age or in any pose.
var outside: [String] = []
for growth in stride(from: 0.0, through: 2600, by: 20) {
    for (tuck, cheer) in [(0.0, 0.0), (1, 0), (0, 1), (0, 1.3), (0.5, 0), (1.3, -0.3)] {
        for shape in PetArt.shapes(growth: growth, mood: tuck > 0 ? .asleep : .radiant, tuck: tuck, cheer: cheer) {
            let box: [Double] // left, top, right, bottom
            switch shape.form {
            case let .ellipse(c, rx, ry): box = [c.x - rx, c.y - ry, c.x + rx, c.y + ry]
            case let .curves(points):
                // Every point of each curve, sampled.
                var xs: [Double] = [], ys: [Double] = []
                for i in stride(from: 0, to: points.count - 1, by: 3) {
                    for step in 0...10 {
                        let t = Double(step) / 10, u = 1 - t
                        let w = [u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t]
                        xs.append((0...3).reduce(0) { $0 + w[$1] * points[i + $1].x })
                        ys.append((0...3).reduce(0) { $0 + w[$1] * points[i + $1].y })
                    }
                }
                let half = shape.stroke == nil ? 0 : shape.width / 2
                box = [xs.min()! - half, ys.min()! - half, xs.max()! + half, ys.max()! + half]
            }
            if box[0] < 0 || box[1] < 0 || box[2] > PetArt.width || box[3] > PetArt.height {
                outside.append("growth \(Int(growth)) tuck \(tuck) cheer \(cheer): \(box.map { Int($0) })")
            }
        }
    }
}
check(outside.isEmpty, "the pet always fits its frame \(outside.prefix(4))")
var g = 0, line: [String] = []
for night in 1...40 { let b = PetStage(growth: g); g += 85; let a = PetStage(growth: g); if a != b { line.append("\(a.title): night \(night)") } }
print("pace at 85/night:", line.joined(separator: ", "))

func svg(_ s: ArtShape) -> String {
    func c(_ v: UInt32?) -> String { v.map { String(format: "#%06X", $0) } ?? "none" }
    func n(_ v: Double) -> String { String(format: "%.2f", v) }
    let style = "fill=\"\(c(s.fill))\" stroke=\"\(c(s.stroke))\" stroke-width=\"\(n(s.width))\" opacity=\"\(s.opacity)\" stroke-linecap=\"round\" stroke-linejoin=\"round\""
    switch s.form {
    case let .ellipse(p, rx, ry): return "<ellipse cx=\"\(n(p.x))\" cy=\"\(n(p.y))\" rx=\"\(n(rx))\" ry=\"\(n(ry))\" \(style)/>"
    case let .curves(points):
        let d = points.enumerated().map { i, p in "\(i == 0 ? "M" : i % 3 == 1 ? "C" : " ")\(n(p.x)) \(n(p.y))" }.joined()
        return "<path d=\"\(d)\" \(style)/>"
    }
}
func pic(_ growth: Double, _ mood: PetMood, tuck: Double = 0, cheer: Double = 0) -> String {
    "<svg viewBox=\"0 0 \(PetArt.width) \(PetArt.height)\">" + PetArt.shapes(growth: growth, mood: mood, tuck: tuck, cheer: cheer).map(svg).joined() + "</svg>"
}
if CommandLine.arguments.count > 1 {
    let out = URL(fileURLWithPath: CommandLine.arguments[1])
    let ages = [0.0, 500, 1200, 2500]
    let rows = [ages.map { pic($0, .happy) }, [499.0, 1199, 2499, 2500].map { pic($0, .happy) },
                ages.map { pic($0, .radiant) }, ages.map { pic($0, .radiant, cheer: 1) }, ages.map { pic($0, .drowsy) },
                ages.map { pic($0, .asleep, tuck: 1) }, [0.02, 0.3, 0.6, 0.9].map { pic(0, .asleep, tuck: $0) }]
    try "<body style=\"margin:0;background:#EEE6DC;width:1440px\"><style>svg{width:360px;height:187px;outline:1px solid #0001}</style>\(rows.joined().joined())"
        .write(to: out.appendingPathComponent("sheet.html"), atomically: true, encoding: .utf8)
    // The icon: Dozy asleep, with the blanket running off the edges.
    func hex(_ v: UInt32) -> String { String(format: "#%06X", v) }
    try """
        <body style="margin:0;background:linear-gradient(#2B2349,#5B4B76);width:1024px;height:1024px;overflow:hidden;position:relative">
        <style>svg{position:absolute}</style>
        <svg width="1024" height="1024"><path d="M768 134A66 66 0 1 0 807 219A53 53 0 0 1 768 134Z" fill="\(hex(PetArt.gold))"/></svg>
        <div style="position:absolute;left:-133px;top:154px;width:1290px;height:671px">\(pic(0, .asleep, tuck: 1))</div>
        <svg width="1024" height="1024"><path d="M-40 704Q512 596 1064 704V1064H-40Z" fill="\(hex(PetArt.quilt))"/>
        <path d="M-40 704Q512 596 1064 704" fill="none" stroke="\(hex(PetArt.cream))" stroke-width="68"/></svg>
        """.write(to: out.appendingPathComponent("icon.html"), atomically: true, encoding: .utf8)
}
exit(failures == 0 ? 0 : 1)
