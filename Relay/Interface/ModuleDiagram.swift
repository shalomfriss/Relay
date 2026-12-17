import SwiftUI

struct ModuleDiagram: View {
    let module: RackModule
    let connectedShape: Int

    var body: some View {
        Canvas { context, size in
            let plot = CGRect(origin: .zero, size: size).insetBy(dx: 7, dy: 5)
            DisplayDrawing.grid(in: plot, context: context, divisions: (8, 4))
            let ink = module.kind.spec.group.ink
            let trace = diagram(in: plot)
            context.stroke(trace, with: .color(ink.opacity(0.16)),
                           style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            context.stroke(trace, with: .color(ink),
                           style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }

    private func diagram(in rect: CGRect) -> Path {
        switch module.kind {
        case .oscillator, .lfo:
            return DisplayDrawing.sampled(rect, samples: 140) { fraction in
                let phase = (fraction * 2.5).truncatingRemainder(dividingBy: 1)
                let width = module.kind == .oscillator ? module.values[2] : 0.5
                let level = module.kind == .lfo ? 0.38 + 0.52 * module.values[1] : 0.84
                switch connectedShape {
                case 0: return sin(2 * .pi * phase) * level
                case 1: return (1 - 4 * abs(phase - 0.5)) * level
                case 2: return (phase * 2 - 1) * level
                default: return (phase < width ? level : -level)
                }
            }
        case .filter:
            return DisplayDrawing.sampled(rect, samples: 98) { x in
                let corner = module.kind.spec.parameters[0].position(module.values[0])
                let distance = (x - corner) * 11
                let fall = 1 / (1 + exp(distance))
                let bell = exp(-distance * distance * 0.67)
                let boost = module.values[1] * 0.55
                switch connectedShape {
                case 1: return -0.72 + bell * (1.06 + boost)
                case 2: return 0.55 - 1.25 * fall + bell * boost
                case 3: return 0.52 - bell * 1.18
                default: return -0.72 + 1.21 * fall + bell * boost
                }
            }
        case .envelope:
            return DisplayDrawing.polyline(rect, points: [
                (0, -0.85), (0.06 + module.values[0] * 0.04, 0.87),
                (0.29 + module.values[1] * 0.039, module.values[2] * 1.65 - 0.85),
                (0.64, module.values[2] * 1.65 - 0.85),
                (min(0.73 + module.values[3] * 0.04, 0.99), -0.85), (1, -0.85)
            ])
        case .mixer:
            var bars = Path()
            for (index, value) in module.values.enumerated() {
                let x = rect.minX + (Double(index) + 0.5) * rect.width / 4
                bars.move(to: CGPoint(x: x, y: rect.maxY - 2))
                bars.addLine(to: CGPoint(x: x, y: rect.maxY - value * (rect.height - 5) - 2))
            }
            return bars.strokedPath(StrokeStyle(lineWidth: 5, lineCap: .round))
        case .vca, .attenuverter, .drive:
            return DisplayDrawing.sampled(rect, samples: 75) { fraction in
                let x = fraction * 2 - 1
                switch module.kind {
                case .vca: return module.values[2] == 0 ? x * 0.79 : x * (0.18 + abs(x) * 0.65)
                case .attenuverter: return min(max(x * module.values[0] + module.values[1] / 2, -0.93), 0.93)
                default: return sin(atan(x * module.values[0])) * 0.91
                }
            }
        case .delay, .reverb:
            return DisplayDrawing.sampled(rect, samples: 143) { fraction in
                let oscillation = sin(fraction * (.pi * 32 + module.values[0] * 16))
                let feedback = module.kind == .delay ? module.values[1] : module.values[0]
                return oscillation * exp(-fraction * (6.0 - feedback * 4)) * 0.88
            }
        case .noise:
            return DisplayDrawing.sampled(rect, samples: 71) { fraction in
                let raw = sin((fraction * 79 + 4.3) * 711.1) * 10_947.2
                return (raw - floor(raw) - 0.5) * module.values[0] * 1.8
            }
        case .multiple:
            var diagram = Path()
            let center = CGPoint(x: rect.midX, y: rect.midY)
            diagram.move(to: CGPoint(x: rect.minX + 7, y: center.y))
            diagram.addLine(to: center)
            for y in [rect.minY + 4, rect.midY, rect.maxY - 4] {
                diagram.move(to: center)
                diagram.addLine(to: CGPoint(x: rect.maxX - 7, y: y))
            }
            return diagram
        case .sampleHold, .quantizer, .divider, .logic, .comparator:
            return DisplayDrawing.sampled(rect, samples: 128) { fraction in
                let steps = self.module.kind == .divider ? [-0.6, 0.68, -0.6, -0.6, 0.68, -0.6, -0.6, 0.68] :
                    [-0.63, -0.15, 0.67, -0.43, 0.10, 0.58, -0.16, 0.42]
                switch module.kind {
                case .quantizer: return floor(fraction * 8) / 5 - 0.80
                case .logic: return Int(fraction * 6) % 2 == 0 ? -0.68 : 0.68
                case .comparator: return fraction < 0.43 ? -0.65 : 0.65
                default: return steps[min(Int(fraction * 8), 7)]
                }
            }
        case .slew:
            return DisplayDrawing.sampled(rect, samples: 90) { fraction in
                let slope = max(1, 13 - self.module.values[0] * 5)
                return fraction < 0.45 ? 0.72 - 1.43 * exp(-fraction * slope) :
                    -0.72 + 1.43 * exp(-(fraction - 0.45) * max(1, 13 - self.module.values[1] * 5))
            }
        case .follower:
            return DisplayDrawing.sampled(rect, samples: 120) { fraction in
                let attack = 10 / (1 + module.values[0] * 6)
                let release = 6 / (1 + module.values[1] * 4)
                let level = fraction < 0.34 ? 1 - exp(-fraction * attack) :
                    (1 - exp(-0.34 * attack)) * exp(-(fraction - 0.34) * release)
                return level * 1.58 - 0.74
            }
        case .ring:
            return DisplayDrawing.sampled(rect, samples: 120) { fraction in
                sin(fraction * .pi * 23) * sin(fraction * .pi * 3.4) * 0.85
            }
        case .string:
            return DisplayDrawing.sampled(rect, samples: 80) { x in
                sin(x * .pi * 17) * exp(-x * (5.5 - min(module.values[2], 3))) * 0.86
            }
        case .scope, .sequencer, .clock, .output, .keyboard, .drums:
            return Path()
        }
    }
}
