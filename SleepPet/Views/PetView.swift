import SwiftUI

/// Draws the shapes from `PetArt`. Growing, tucking in and cheering all animate.
struct PetView: View, Animatable {
    private var growth: Double
    private var tuck: Double
    private var cheer: Double
    private let mood: PetMood
    /// Keeps a bouncy animation from showing the next stage for a moment.
    private let limit: Double

    init(growth: Int, mood: PetMood, cheering: Bool = false) {
        self.growth = Double(growth)
        self.mood = mood
        tuck = mood == .asleep ? 1 : 0
        cheer = cheering ? 1 : 0
        limit = PetStage(growth: growth).next.map { Double($0.threshold) - 1 } ?? .infinity
    }

    var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
        get { AnimatablePair(growth, AnimatablePair(tuck, cheer)) }
        set {
            growth = newValue.first
            tuck = newValue.second.first
            cheer = newValue.second.second
        }
    }

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / PetArt.width, size.height / PetArt.height)
            context.translateBy(x: (size.width - PetArt.width * scale) / 2, y: (size.height - PetArt.height * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            for shape in PetArt.shapes(growth: min(max(growth, 0), limit), mood: mood, tuck: tuck, cheer: cheer) {
                let path = shape.path
                if let fill = shape.fill {
                    context.fill(path, with: .color(Color(hex: fill).opacity(shape.opacity)))
                }
                if let stroke = shape.stroke {
                    context.stroke(path, with: .color(Color(hex: stroke).opacity(shape.opacity)),
                                   style: StrokeStyle(lineWidth: shape.width, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .aspectRatio(PetArt.width / PetArt.height, contentMode: .fit)
    }
}

extension ArtShape {
    var path: Path {
        switch form {
        case let .ellipse(center, rx, ry):
            return Path(ellipseIn: CGRect(x: center.x - rx, y: center.y - ry, width: rx * 2, height: ry * 2))
        case let .curves(points):
            let points = points.map { CGPoint(x: $0.x, y: $0.y) }
            var path = Path()
            path.move(to: points[0])
            for i in stride(from: 3, to: points.count, by: 3) {
                path.addCurve(to: points[i], control1: points[i - 2], control2: points[i - 1])
            }
            return path
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}
