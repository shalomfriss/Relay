import SwiftUI

struct AmberGauge: View {
    let channel: String
    let peak: Float
    private let scale = [-40.0, -24, -12, -6, -3, 0, 3]
    private let labels = ["−40", "−24", "−12", "−6", "−3", "0", "+3"]

    var body: some View {
        let level = Double(20 * log10(max(peak, 0.001)))
        Canvas { context, size in
            let width = size.width
            let height = size.height
            let pivot = CGPoint(x: width / 2, y: height + 14)
            let radius = height * 0.81 + 13

            func point(_ progress: Double, at radius: Double) -> CGPoint {
                let radians = (-0.57 + 1.14 * progress)
                return CGPoint(x: pivot.x + sin(radians) * radius, y: pivot.y - cos(radians) * radius)
            }
            for index in 0...30 {
                let major = index % 5 == 0
                let amount = Double(index) / 30
                var tick = Path()
                tick.move(to: point(amount, at: radius))
                tick.addLine(to: point(amount, at: radius - (major ? 4.0 : 2.1)))
                context.stroke(tick, with: .color(index > 24 ? Color(rgb: 0x9D260A) : Color(rgb: 0x2C1A0B)),
                               lineWidth: major ? 0.8 : 0.47)
                if major {
                    let text = Text(labels[index / 5]).font(Theme.mono(5.4, .semibold))
                        .foregroundStyle(Color(rgb: index > 24 ? 0x8C2004 : 0x322514))
                    context.draw(text, at: point(amount, at: radius + 5.7))
                }
            }
            let needlePosition = meterPosition(level)
            var needle = Path()
            needle.move(to: pivot)
            needle.addLine(to: point(needlePosition, at: radius + 1))
            context.stroke(needle, with: .color(.black.opacity(0.34)), lineWidth: 2.7)
            context.stroke(needle, with: .color(Color(rgb: 0x503015)), lineWidth: 1.0)
            let label = Text(channel).font(Theme.mono(7.5, .bold)).foregroundStyle(Color(rgb: 0x28180A))
            context.draw(label, at: CGPoint(x: width / 2, y: height - 6))
        }
        .background {
            RoundedRectangle(cornerRadius: 4)
                .fill(RadialGradient(colors: [Color(rgb: 0xFFE6A9), Color(rgb: 0xF4BA67), Color(rgb: 0xAC5D22)],
                                     center: .bottom, startRadius: 4, endRadius: 77))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 4)
                .strokeBorder(Color(rgb: 0x51311A).opacity(0.84), lineWidth: 1.15)
        }
        .clipShape(.rect(cornerRadius: 4))
        .padding(2)
        .background(Theme.ink, in: .rect(cornerRadius: 5))
        .overlay {
            RoundedRectangle(cornerRadius: 5).strokeBorder(Color(rgb: 0xB77C43).opacity(0.63), lineWidth: 0.7)
        }
        .shadow(color: Color(rgb: 0xE58D43).opacity(0.17), radius: 7)
        .accessibilityLabel("\(channel == "L" ? "Left" : "Right") stereo level")
        .accessibilityValue("\(Int(max(-60, level.rounded()))) decibels")
    }
    private func meterPosition(_ value: Double) -> Double {
        guard let lower = scale.first, value > lower else { return 0.02 }
        for index in 1..<scale.count where value <= scale[index] {
            let fraction = (value - scale[index - 1]) / (scale[index] - scale[index - 1])
            return (Double(index - 1) + fraction) / Double(scale.count - 1)
        }
        return 0.98
    }

}
