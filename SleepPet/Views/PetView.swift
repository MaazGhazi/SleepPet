import SwiftUI

/// Draws the shapes from `PetArt`.
struct PetView: View {
    var stage: PetStage
    var mood: PetMood
    var progress: Double

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 100
            context.translateBy(x: (size.width - 100 * scale) / 2, y: (size.height - 100 * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            for shape in PetArt.shapes(stage: stage, mood: mood, progress: progress) {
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
        .aspectRatio(1, contentMode: .fit)
    }
}

extension ArtShape {
    var path: Path {
        switch form {
        case let .ellipse(cx, cy, rx, ry):
            return Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
        case let .path(steps):
            var path = Path()
            for step in steps {
                switch step {
                case let .move(x, y): path.move(to: CGPoint(x: x, y: y))
                case let .line(x, y): path.addLine(to: CGPoint(x: x, y: y))
                case let .quad(cx, cy, x, y):
                    path.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: cx, y: cy))
                case .close: path.closeSubpath()
                }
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
