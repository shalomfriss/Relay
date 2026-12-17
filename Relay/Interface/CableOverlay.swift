import SwiftUI

struct CableDrag {
    let origin: Jack
    let location: CGPoint
    let color: CableColor
    let snapped: Bool
}

struct CableOverlay: View {
    let cables: [PatchCable]
    let positions: [Jack: CGPoint]
    let drag: CableDrag?
    let pending: Jack?
    let showCables: Bool
    let motionModule: UUID?
    let sway: CGSize

    var body: some View {
        Canvas { context, _ in
            if showCables {
                for (index, cable) in cables.enumerated() {
                    guard let source = positions[cable.source], let target = positions[cable.target] else { continue }
                    let active = pending == cable.source || pending == cable.target
                    let moving = cable.source.module == motionModule || cable.target.module == motionModule
                    let opacity = moving || active ? 1 : pending == nil ? 0.75 : 0.32
                    draw(from: source, to: target, color: cable.color.paint, opacity: opacity,
                         groove: index % 5, sway: moving ? sway : .zero, context: context)
                }
            }
            if let drag, let origin = positions[drag.origin] {
                draw(from: origin, to: drag.location, color: drag.color.paint,
                     opacity: drag.snapped ? 1 : 0.84, groove: 3, sway: .zero, context: context)
            }
        }
    }

    private func draw(from source: CGPoint, to target: CGPoint, color: Color, opacity: Double,
                      groove: Int, sway: CGSize, context: GraphicsContext) {
        var cable = Path()
        cable.move(to: source)
        let (startControl, endControl) = CableCurve.controls(from: source, to: target, groove: groove, sway: sway)
        cable.addCurve(to: target, control1: startControl, control2: endControl)
        context.stroke(cable.offsetBy(dx: 0.65, dy: 3.2), with: .color(.black.opacity(opacity * 0.63)),
                       style: StrokeStyle(lineWidth: 7.1, lineCap: .round))
        context.stroke(cable, with: .color(.black.opacity(opacity * 0.86)),
                       style: StrokeStyle(lineWidth: 5.7, lineCap: .round))
        context.stroke(cable, with: .color(color.opacity(opacity)),
                       style: StrokeStyle(lineWidth: 3.95, lineCap: .round))
        context.stroke(cable.offsetBy(dx: -0.56, dy: -0.62), with: .color(Theme.text.opacity(opacity * 0.38)),
                       style: StrokeStyle(lineWidth: 0.89, lineCap: .round))
        for contact in [source, target] {
            let terminal = CGRect(x: contact.x - 4.1, y: contact.y - 4.1, width: 8.2, height: 8.2)
            context.fill(Path(ellipseIn: terminal), with: .color(color.opacity(0.87)))
            context.stroke(Path(ellipseIn: terminal), with: .color(.black.opacity(0.57)), lineWidth: 0.75)
        }
    }
}
