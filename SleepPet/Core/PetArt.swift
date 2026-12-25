import Foundation

/// One flat shape of the pet, in the units of `PetArt`.
struct ArtShape {
    struct Point {
        var x, y: Double
        init(_ x: Double, _ y: Double) {
            self.x = x
            self.y = y
        }
    }
    enum Form {
        case ellipse(Point, rx: Double, ry: Double)
        /// A start point, then three points for each curve: two controls and where it ends.
        case curves([Point])
    }

    var form: Form
    var fill: UInt32?
    var stroke: UInt32?
    var width = 0.0
    var opacity = 1.0

    fileprivate func placed(scale: Double, x: Double, y: Double) -> ArtShape {
        func place(_ p: Point) -> Point { Point(x + p.x * scale, y + p.y * scale) }
        var copy = self
        copy.width *= scale
        switch form {
        case let .ellipse(center, rx, ry): copy.form = .ellipse(place(center), rx: rx * scale, ry: ry * scale)
        case let .curves(points): copy.form = .curves(points.map(place))
        }
        return copy
    }
}

/// Dozy: a soft body, two floppy ears and a small face, all in flat colours.
/// It stays crisp at any size, and the ears, arms and blanket can move.
enum PetArt {
    /// The size of the drawing, with room for raised ears. The pet stands in the middle, near the bottom edge.
    static let width = 200.0, height = 104.0

    static let fur: UInt32 = 0xB8ADD0, ear: UInt32 = 0xA093BE, cream: UInt32 = 0xFFF0D8
    static let ink: UInt32 = 0x42334C, cheek: UInt32 = 0xEDB9BF, gold: UInt32 = 0xE8C77F
    static let cap: UInt32 = 0x7E86B8, quilt: UInt32 = 0x8C93C4

    /// `tuck` pulls up the blanket and `cheer` lifts the ears and arms, both from 0 to 1.
    static func shapes(growth: Double, mood: PetMood, tuck: Double = 0, cheer: Double = 0) -> [ArtShape] {
        let stage = PetStage(growth: Int(growth)), build = Build(growth: growth)
        // Springy animations overshoot. A little of that is charming; more would leave the frame.
        let tuck = min(max(tuck, 0), 1), cheer = min(max(cheer, 0), 1.05)
        let sides = [-1.0, 1.0], detail = build.eyes / 23
        // Under the blanket the pet settles: a bit wider and a bit lower.
        let w = build.width * (1 + 0.1 * tuck), h = build.height * (1 - 0.1 * tuck)
        let eyeY = -build.face - (stage == .baby ? 5 : 1) * tuck

        var art = [oval(0, 3, w * 1.02, 4.4, ink, opacity: 0.1)]
        if tuck < 0.5 {
            art += sides.map { oval($0 * w * 0.42, -2, 15 * detail, 8 * detail, ear) }
        }
        if cheer > 0.02 {
            art += sides.map {
                petal(x: $0 * w * 0.9, y: -h * 0.32, side: $0, angle: 30 + 92 * cheer,
                      length: 27 * detail * min(cheer * 2.5, 1), width: 20 * detail * min(cheer * 2.5, 1))
            }
        }
        art.append(blob(bodyOutline, fur, width: w, height: h))
        art += sides.map { oval($0 * build.eyes * 1.46, eyeY + 11 * detail, 7.6 * detail, 4.8 * detail, cheek) }
        if stage == .grown && tuck < 0.6 {
            // A gold disc with a fur-coloured bite is a crescent moon.
            art += [oval(0, -h * 0.15, 11, 11, gold), oval(10.8, -h * 0.15 - 4.9, 8.8, 8.8, fur)]
        }

        // Long ears are heavier, so they lift less.
        let lift = cheer * [0.7, 0.6, 0.4, 0.28][stage.rawValue] + (mood == .radiant ? 0.08 : 0)
        art += sides.map {
            petal(x: $0 * w * 0.7, y: -h * 0.84, side: $0, angle: mix(33 + 11 * tuck, 132, lift),
                  length: build.earLength, width: build.earWidth,
                  bend: build.earLength * mix(-0.24, 0.16, lift))
        }
        art += face(mood, eyes: build.eyes, y: eyeY, detail)
        if stage == .teen || stage == .grown { art += nightcap(w, top: -h, detail) }
        if tuck > 0.02 { art += blanket(w, height: (-eyeY - 27 * detail) * tuck, detail * min(tuck * 2, 1)) }
        return art.map { $0.placed(scale: build.scale, x: width / 2, y: 98) }
    }

    /// The body's measurements. They grow a little every night, not only at a new stage.
    private struct Build {
        var width, height, earLength, earWidth, face, eyes, scale: Double

        private static let stages = [
            Build(width: 60, height: 92, earLength: 50, earWidth: 28, face: 45, eyes: 20.5, scale: 0.8),
            Build(width: 65, height: 112, earLength: 72, earWidth: 30, face: 58, eyes: 22, scale: 0.7),
            Build(width: 70, height: 132, earLength: 94, earWidth: 32, face: 73, eyes: 23.5, scale: 0.57),
            Build(width: 78, height: 152, earLength: 122, earWidth: 35, face: 87, eyes: 26, scale: 0.53),
        ]

        private init(width: Double, height: Double, earLength: Double, earWidth: Double, face: Double, eyes: Double,
                     scale: Double) {
            (self.width, self.height, self.earLength, self.earWidth) = (width, height, earLength, earWidth)
            (self.face, self.eyes, self.scale) = (face, eyes, scale)
        }

        init(growth: Double) {
            let stage = PetStage(growth: Int(growth))
            self = Self.stages[stage.rawValue]
            guard let next = stage.next else { return }
            // Halfway there by the end of a stage, so moving up is still a visible step.
            let progress = max(growth - Double(stage.threshold), 0) / Double(next.threshold - stage.threshold) / 2
            let goal = Self.stages[next.rawValue]
            for part in [\Build.width, \.height, \.earLength, \.earWidth, \.face, \.eyes] {
                self[keyPath: part] = mix(self[keyPath: part], goal[keyPath: part], progress)
            }
        }
    }

    // MARK: Parts, measured from the middle of the feet

    private static func face(_ mood: PetMood, eyes: Double, y: Double, _ d: Double) -> [ArtShape] {
        let both = [-eyes, eyes], mouth = y + 8 * d
        switch mood {
        case .asleep:
            return both.map { arc($0, y, 7 * d, dip: 6.5 * d, 3.3 * d) } + [arc(0, mouth, 5.5 * d, dip: 4 * d, 3.1 * d)]
        case .radiant:
            var laugh = blob(laughOutline, ink, width: 8.5 * d, height: 13.3 * d, y: mouth)
            laugh.stroke = ink // rounds the corners
            laugh.width = 2.4 * d
            return both.map { arc($0, y + 3 * d, 7 * d, dip: -9 * d, 3.5 * d) } + [laugh]
        case .happy, .waiting:
            return both.map { oval($0, y, 5.9 * d, 7.4 * d, ink) } + [arc(0, mouth, 5.5 * d, dip: 6 * d, 3.1 * d)]
        case .drowsy:
            return both.map { oval($0, y + 1.5 * d, 5.9 * d, 2.9 * d, ink) } + [arc(0, mouth, 4.5 * d, dip: 3 * d, 3.1 * d)]
        }
    }

    private static func nightcap(_ w: Double, top: Double, _ d: Double) -> [ArtShape] {
        [blob(capOutline, cap, width: w, height: 42, y: top + 10),
         oval(w * 1.08, top + 45, 9 * d, 9 * d, gold),
         arc(0, top + 28, w * 0.59, dip: -16, 15.5 * d, cream)]
    }

    private static func blanket(_ w: Double, height: Double, _ d: Double) -> [ArtShape] {
        [blob(blanketOutline, quilt, width: w * 1.14, height: max(height - 1, 1), y: 4),
         arc(0, 7 - height, w * 1.07, dip: -14, 13.5 * d, cream)]
    }

    /// An ear or arm: narrow where it's attached, round at the tip. An angle of 0 hangs straight down.
    private static func petal(x: Double, y: Double, side: Double, angle: Double, length: Double, width: Double,
                              bend: Double = 0) -> ArtShape {
        let s = sin(angle * .pi / 180), c = cos(angle * .pi / 180)
        let points = petalOutline.map { point -> ArtShape.Point in
            let across = point.x * width + point.sway * bend, along = point.y * length
            return .init(x + side * (across * c + along * s), y + along * c - across * s)
        }
        return ArtShape(form: .curves(points), fill: ear)
    }

    // MARK: Outlines
    // Shares of a part's width and height: a start point, then three points for each curve.

    private typealias Outline = [(x: Double, y: Double)]

    private static let bodyOutline: Outline = [
        (0, -1), (0.68, -1), (0.94, -0.74), (1, -0.4), (1.09, -0.1), (0.8, 0), (0.4, 0), (0.1, 0), (-0.1, 0), (-0.4, 0),
        (-0.8, 0), (-1.09, -0.1), (-1, -0.4), (-0.94, -0.74), (-0.68, -1), (0, -1),
    ]
    /// `sway` is how much each point follows the ear's bend: nothing at the root, all of it at the tip.
    private static let petalOutline: [(x: Double, y: Double, sway: Double)] = [
        (0, -0.13, 0), (0.38, -0.13, 0), (0.52, 0.24, 0), (0.5, 0.62, 0.45), (0.48, 0.93, 0.82), (0.28, 1.03, 1),
        (0, 1.03, 1), (-0.28, 1.03, 1), (-0.52, 0.93, 0.82), (-0.5, 0.62, 0.45), (-0.48, 0.24, 0), (-0.38, -0.13, 0),
        (0, -0.13, 0),
    ]
    private static let capOutline: Outline = [
        (-0.59, 0.38), (-0.55, -0.62), (-0.1, -1), (0.39, -0.86), (0.9, -0.67), (1.1, 0.05), (1.08, 0.71),
        (0.98, 0.29), (0.82, 0.02), (0.61, 0.14),
    ]
    private static let blanketOutline: Outline = [
        (-1, -1), (-0.3, -1), (0.3, -1), (1, -1), (1.12, -0.4), (1.08, 0), (0.86, 0), (0.3, 0), (-0.3, 0), (-0.86, 0),
        (-1.08, 0), (-1.12, -0.4), (-1, -1),
    ]
    private static let laughOutline: Outline = [(-1, 0), (-0.3, 0), (0.3, 0), (1, 0), (1, 1), (-1, 1), (-1, 0)]

    // MARK: Shapes

    private static func oval(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ color: UInt32,
                             opacity: Double = 1) -> ArtShape {
        ArtShape(form: .ellipse(.init(x, y), rx: rx, ry: ry), fill: color, opacity: opacity)
    }

    private static func blob(_ outline: Outline, _ color: UInt32, width: Double, height: Double,
                             y: Double = 0) -> ArtShape {
        ArtShape(form: .curves(outline.map { .init($0.x * width, y + $0.y * height) }), fill: color)
    }

    /// A curved line centred on x. Its middle sits half of `dip` lower than its ends.
    private static func arc(_ x: Double, _ y: Double, _ half: Double, dip: Double, _ width: Double,
                            _ color: UInt32 = ink) -> ArtShape {
        let third = half / 3, low = y + dip / 1.5
        return ArtShape(form: .curves([.init(x - half, y), .init(x - third, low), .init(x + third, low), .init(x + half, y)]),
                        stroke: color, width: width)
    }

    private static func mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
}
