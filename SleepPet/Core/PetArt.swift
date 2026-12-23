import Foundation

/// The pet as plain shapes on a 100 x 100 canvas, so it stays crisp at any size.
struct ArtShape {
    enum Step {
        case move(Double, Double), line(Double, Double)
        case quad(Double, Double, Double, Double) // control point, then end point
        case close
    }
    enum Form { case ellipse(cx: Double, cy: Double, rx: Double, ry: Double), path([Step]) }

    var form: Form
    var fill: UInt32?
    var stroke: UInt32?
    var width = 0.0
    var opacity = 1.0
}

enum PetArt {
    static let fur: UInt32 = 0xA99BF5, furDark: UInt32 = 0x8573DE, belly: UInt32 = 0xDDD6FF
    static let ink: UInt32 = 0x2A2050, cheek: UInt32 = 0xFF9EC4, gold: UInt32 = 0xFFD66B
    static let cap: UInt32 = 0x3F7FD6, white: UInt32 = 0xFFFFFF

    static func shapes(stage: PetStage, mood: PetMood, progress: Double) -> [ArtShape] {
        if stage == .egg { return egg(cracked: progress >= 0.5) }

        // Older pets are taller, with a relatively smaller head.
        let headY = [0, 58, 45, 40, 38][stage.rawValue].asDouble
        let headR = [0, 27, 26, 25, 25][stage.rawValue].asDouble
        var art: [ArtShape] = []

        if stage == .grown {
            for (x, y, r) in [(12.0, 24.0, 5.0), (88, 34, 4), (91, 62, 3), (9, 55, 3)] { art.append(star(x, y, r)) }
        }
        if stage.rawValue >= PetStage.kid.rawValue {
            let bodyY = 74.0, rx = [0, 0, 17, 20, 23][stage.rawValue].asDouble
            art.append(curve([.move(50 + rx - 4, 84), .quad(50 + rx + 17, 86, 50 + rx + 11, 66)], furDark, 7))
            art.append(oval(50 - rx * 0.55, 92, 8, 4.5, furDark))
            art.append(oval(50 + rx * 0.55, 92, 8, 4.5, furDark))
            art.append(oval(50, bodyY, rx, 19, fur))
            art.append(oval(50, bodyY + 3, rx * 0.62, 13, belly))
            art.append(oval(50 - rx + 1, 73, 5, 8, furDark))
            art.append(oval(50 + rx - 1, 73, 5, 8, furDark))
        } else {
            art.append(oval(40, 85, 7, 4, furDark))
            art.append(oval(60, 85, 7, 4, furDark))
        }

        for side in [-1.0, 1.0] {
            let x = 50 + side * headR * 0.62, y = headY - headR * 0.8
            art.append(ear(x, y, side, headR * 0.42, furDark))
            art.append(ear(x, y + 2, side, headR * 0.24, cheek))
        }
        art.append(oval(50, headY, headR * 1.12, headR, fur))
        art += face(headY + 3, mood)

        if stage == .teen || stage == .grown { art += nightcap(top: headY - headR) }
        if stage == .grown { art.append(moon(50, 75, 6.5)) }
        return art
    }

    // MARK: Parts

    private static func egg(cracked: Bool) -> [ArtShape] {
        var art = [
            ArtShape(form: .path([.move(50, 16), .quad(78, 22, 78, 60), .quad(77, 90, 50, 90),
                                  .quad(23, 90, 22, 60), .quad(22, 22, 50, 16), .close]), fill: belly),
            oval(36, 48, 5, 6, fur), oval(63, 38, 4, 5, fur), oval(66, 70, 6, 6, fur), oval(40, 76, 4, 4, fur),
            ArtShape(form: .ellipse(cx: 42, cy: 31, rx: 5, ry: 7), fill: white, opacity: 0.7),
        ]
        if cracked {
            art.append(curve([.move(23, 56), .line(33, 61), .line(41, 53), .line(50, 62),
                              .line(58, 54), .line(67, 61), .line(77, 55)], ink, 2))
        }
        return art
    }

    private static func face(_ y: Double, _ mood: PetMood) -> [ArtShape] {
        var art = [oval(32, y + 7, 4, 2.6, cheek), oval(68, y + 7, 4, 2.6, cheek)]
        for x in [39.0, 61.0] {
            switch mood {
            case .asleep:
                art.append(curve([.move(x - 5, y), .quad(x, y + 5, x + 5, y)], ink, 2.2))
            case .radiant:
                art.append(curve([.move(x - 5, y + 2), .quad(x, y - 6, x + 5, y + 2)], ink, 2.4))
            case .happy, .waiting:
                art.append(oval(x, y, 4, 5, ink))
                art.append(oval(x + 1.4, y - 1.8, 1.4, 1.7, white))
            case .drowsy:
                art.append(oval(x, y + 1, 4, 3.4, ink))
                art.append(ArtShape(form: .path([.move(x - 5, y - 4), .line(x + 5, y - 4), .line(x + 5, y + 0.5),
                                                 .line(x - 5, y + 0.5), .close]), fill: fur))
                art.append(curve([.move(x - 4.6, y + (x < 50 ? 1.6 : -0.6)), .quad(x, y - 0.6, x + 4.6, y + (x < 50 ? -0.6 : 1.6))], ink, 1.6))
            }
        }
        switch mood {
        case .radiant:
            art.append(ArtShape(form: .path([.move(44, y + 6), .quad(50, y + 17, 56, y + 6), .close]), fill: ink))
        case .happy:
            art.append(curve([.move(45, y + 7), .quad(50, y + 12, 55, y + 7)], ink, 2))
        case .waiting, .asleep:
            art.append(oval(50, y + 9, 1.8, 1.8, ink))
        case .drowsy:
            art.append(curve([.move(47, y + 8), .quad(50, y + 10.5, 53, y + 8)], ink, 2))
        }
        return art
    }

    private static func nightcap(top y: Double) -> [ArtShape] {
        [
            ArtShape(form: .path([.move(33, y + 7), .quad(40, y - 15, 62, y - 11), .quad(80, y - 7, 80, y + 9),
                                  .quad(72, y - 1, 66, y + 6), .close]), fill: cap),
            curve([.move(32, y + 8), .quad(50, y, 68, y + 8)], white, 5),
            oval(80, y + 11, 4, 4, white),
        ]
    }

    private static func ear(_ x: Double, _ y: Double, _ side: Double, _ r: Double, _ color: UInt32) -> ArtShape {
        ArtShape(form: .path([.move(x - r, y + r), .quad(x + side * r * 0.4, y - r * 2.4, x + r, y + r), .close]),
                 fill: color)
    }

    private static func moon(_ x: Double, _ y: Double, _ r: Double) -> ArtShape {
        ArtShape(form: .path([.move(x + r * 0.4, y - r), .quad(x - r * 1.5, y - r * 0.8, x - r * 0.7, y + r * 0.5),
                              .quad(x, y + r * 1.4, x + r, y + r * 0.4), .quad(x - r * 0.5, y + r * 0.4, x + r * 0.4, y - r),
                              .close]), fill: gold)
    }

    private static func star(_ x: Double, _ y: Double, _ r: Double) -> ArtShape {
        ArtShape(form: .path([.move(x, y - r), .quad(x, y, x + r, y), .quad(x, y, x, y + r),
                              .quad(x, y, x - r, y), .quad(x, y, x, y - r), .close]), fill: gold)
    }

    private static func oval(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ color: UInt32) -> ArtShape {
        ArtShape(form: .ellipse(cx: cx, cy: cy, rx: rx, ry: ry), fill: color)
    }

    private static func curve(_ steps: [ArtShape.Step], _ color: UInt32, _ width: Double) -> ArtShape {
        ArtShape(form: .path(steps), stroke: color, width: width)
    }
}

private extension Int {
    var asDouble: Double { Double(self) }
}
