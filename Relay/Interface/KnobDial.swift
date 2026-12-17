import SwiftUI

struct KnobDial: View {
    let position: Double
    let ink: Color

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            let unit = min(size.width, size.height) / 33
            func point(radius: Double, angle: Double) -> CGPoint {
                let radians = (angle - 90) * .pi / 180
                return CGPoint(x: center.x + cos(radians) * radius * unit,
                               y: center.y + sin(radians) * radius * unit)
            }
            func ring(_ radius: Double) -> Path {
                let scaled = radius * unit
                return Path(ellipseIn: CGRect(x: center.x - scaled, y: center.y - scaled,
                                              width: scaled * 2, height: scaled * 2))
            }
            for index in 0...16 {
                let amount = Double(index) / 16
                let angle = -134 + amount * 268
                var tick = Path()
                tick.move(to: point(radius: index % 4 == 0 ? 14.2 : 15.1, angle: angle))
                tick.addLine(to: point(radius: 16.4, angle: angle))
                context.stroke(tick, with: .color(amount <= position ? Theme.brass.opacity(0.93) : Theme.text.opacity(0.48)),
                               lineWidth: index % 4 == 0 ? 1.0 : 0.65)
            }
            context.fill(ring(13.0).offsetBy(dx: 0, dy: 1.8), with: .color(.black.opacity(0.88)))
            context.fill(ring(12.3), with: .linearGradient(
                Gradient(colors: [Color(rgb: 0x77614A), Color(rgb: 0x211B15), Color(rgb: 0x0D0A07)]),
                startPoint: CGPoint(x: center.x - 6, y: center.y - 12),
                endPoint: CGPoint(x: center.x + 5, y: center.y + 12)
            ))
            for index in 0..<36 {
                let angle = Double(index) * 10.0
                var groove = Path()
                groove.move(to: point(radius: 10.4, angle: angle))
                groove.addLine(to: point(radius: 12, angle: angle))
                context.stroke(groove, with: .color(index % 2 == 0 ? .black.opacity(0.57) : .white.opacity(0.19)),
                               lineWidth: 0.65)
            }
            let steel = Gradient(stops: [
                .init(color: Color(rgb: 0xBDAD96), location: 0),
                .init(color: Color(rgb: 0x7D6952), location: 0.18),
                .init(color: Color(rgb: 0xD6C4A8), location: 0.31),
                .init(color: Color(rgb: 0xF6DDB3), location: 0.43),
                .init(color: Color(rgb: 0x8A7153), location: 0.55),
                .init(color: Color(rgb: 0xA28A6D), location: 0.72),
                .init(color: Color(rgb: 0xEAD6B6), location: 0.89),
                .init(color: Color(rgb: 0xBDAD96), location: 1)
            ])
            context.fill(ring(10.85), with: .conicGradient(steel, center: center, angle: .degrees(-28)))
            for index in 1...13 {
                let r = 1.0 + Double(index) * 0.72
                let tint: Color = index % 2 == 0 ? .white.opacity(0.16) : .black.opacity(0.12)
                context.stroke(ring(r), with: .color(tint), lineWidth: 0.28 * unit)
            }
            context.stroke(ring(10.62), with: .color(Theme.text.opacity(0.63)), lineWidth: 0.55 * unit)
            let angle = -134 + 268 * position
            var indicator = Path()
            indicator.move(to: point(radius: 5.4, angle: angle))
            indicator.addLine(to: point(radius: 10.6, angle: angle))
            context.stroke(indicator, with: .color(Theme.ink),
                           style: StrokeStyle(lineWidth: 1.7 * unit, lineCap: .round))
            var marker = Path()
            marker.move(to: point(radius: 11.1, angle: angle))
            marker.addLine(to: point(radius: 12.4, angle: angle))
            context.stroke(marker, with: .color(ink), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        }
        .accessibilityHidden(true)
    }
}
