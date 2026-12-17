import SwiftUI

enum DisplayDrawing {
    static func grid(in area: CGRect, context: GraphicsContext, divisions: (Int, Int)) {
        var strokes = Path()
        for index in 0...divisions.0 {
            let x = area.minX + Double(index) / Double(divisions.0) * area.width
            strokes.move(to: CGPoint(x: x, y: area.minY))
            strokes.addLine(to: CGPoint(x: x, y: area.maxY))
        }
        for index in 0...divisions.1 {
            let y = area.minY + Double(index) / Double(divisions.1) * area.height
            strokes.move(to: CGPoint(x: area.minX, y: y))
            strokes.addLine(to: CGPoint(x: area.maxX, y: y))
        }
        context.stroke(strokes, with: .color(Theme.mint.opacity(0.12)), lineWidth: 0.5)
        var axis = Path()
        axis.move(to: CGPoint(x: area.minX, y: area.midY))
        axis.addLine(to: CGPoint(x: area.maxX, y: area.midY))
        context.stroke(axis, with: .color(Theme.mint.opacity(0.24)), lineWidth: 0.6)
    }

    static func polyline(_ area: CGRect, points: [(Double, Double)]) -> Path {
        var path = Path()
        for (index, point) in points.enumerated() {
            let location = CGPoint(x: area.minX + point.0 * area.width,
                                   y: area.midY - point.1 * area.height / 2)
            if index == 0 { path.move(to: location) } else { path.addLine(to: location) }
        }
        return path
    }

    static func sampled(_ area: CGRect, samples: Int, _ sample: (Double) -> Double) -> Path {
        polyline(area, points: (0..<samples).map {
            let fraction = Double($0) / Double(samples - 1)
            return (fraction, sample(fraction))
        })
    }
}
