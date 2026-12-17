import SwiftUI

struct ScopeDisplay: View {
    let module: RackModule
    let store: RackStore

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 30)) { _ in
            let samples = store.audio.scope(module.id)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text("SIGNAL")
                    Spacer()
                    Text(module.kind.spec.parameters[0].display(module.values[0]))
                }
                .foregroundStyle(Theme.mint)
                .font(Theme.mono(8, .semibold)).tracking(0.7)
                Canvas { context, size in
                    let plot = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
                    DisplayDrawing.grid(in: plot, context: context, divisions: (12, 4))
                    guard samples.count > 1 else { return }
                    let points = samples.enumerated().map { index, value in
                        (Double(index) / Double(samples.count - 1), min(max(Double(value) * module.values[1], -1), 1))
                    }
                    let trace = DisplayDrawing.polyline(plot, points: points)
                    context.stroke(trace, with: .color(Theme.mint.opacity(0.19)),
                                   style: StrokeStyle(lineWidth: 4.3, lineJoin: .round))
                    context.stroke(trace, with: .color(Theme.mint),
                                   style: StrokeStyle(lineWidth: 1, lineJoin: .round))
                }
            }
            .padding(7)
        }
        .accessibilityLabel("Oscilloscope, " + module.kind.spec.parameters[0].display(module.values[0]))
    }
}
