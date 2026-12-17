import SwiftUI

struct RackMasterPanel: View {
    let store: RackStore
    var includesFrequency = true

    var body: some View {
        let filter = store.patch.modules.first { $0.kind == .filter }
        let output = store.patch.modules.first { $0.kind == .output }
        HStack(spacing: 9) {
            if includesFrequency, let filter {
                CutoffScale(value: filter.values[0])
                    .frame(width: 115, height: 43)
            }
            TimelineView(.periodic(from: .now, by: 1.0 / 29)) { _ in
                HStack(spacing: 4) {
                    AmberGauge(channel: "L", peak: store.audio.peak(0))
                    AmberGauge(channel: "R", peak: store.audio.peak(1))
                }
            }
            .frame(width: 148, height: 45)
            if let output, let level = output.values.first,
               let spec = output.kind.spec.parameters.first {
                RackKnob(spec: spec.renamed("Master"), value: level, ink: Theme.copper,
                         begin: store.beginGesture, change: { value, record in
                    store.setParameter(output.id, index: 0, value: value, record: record)
                }, end: store.endGesture)
                .frame(width: 43)
                Divider().overlay(Theme.border)
            }
            Circle()
                .fill(store.isOnline ? Color(rgb: 0xFF4F2B) : Color(rgb: 0x653324))
                .overlay { Circle().strokeBorder(.black.opacity(0.67), lineWidth: 0.6) }
                .shadow(color: Color(rgb: 0xFF480E).opacity(store.isOnline ? 0.72 : 0), radius: 4)
                .frame(width: 6, height: 6)
                .accessibilityLabel(store.isOnline ? "Audio engine on" : "Audio engine off")
        }
        .padding(.horizontal, 9)
        .frame(height: 55)
        .background {
            RoundedRectangle(cornerRadius: 7)
                .fill(LinearGradient(colors: [Color(rgb: 0x10100D), Color(rgb: 0x20180F), Color(rgb: 0x15110D)],
                                     startPoint: .top, endPoint: .bottom))
        }
        .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(Theme.brass.opacity(0.48), lineWidth: 1) }
        .shadow(color: .black.opacity(0.65), radius: 2, y: 2)
    }
}

private struct CutoffScale: View {
    let value: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("FILTER CUTOFF")
                .font(Theme.mono(7, .semibold)).tracking(0.8)
                .foregroundStyle(Theme.brass)
            Canvas { context, size in
                let left = 3.0
                let right = size.width - 3
                let baseline = size.height - 2
                var scale = Path()
                scale.move(to: CGPoint(x: left, y: baseline))
                scale.addLine(to: CGPoint(x: right, y: baseline))
                for index in 0...38 {
                    let x = left + (right - left) * Double(index) / 38
                    let length = index % 8 == 0 ? 8.0 : index % 2 == 0 ? 4.4 : 2.6
                    scale.move(to: CGPoint(x: x, y: baseline))
                    scale.addLine(to: CGPoint(x: x, y: baseline - length))
                }
                context.stroke(scale, with: .color(Theme.copper.opacity(0.76)), lineWidth: 0.7)
                let shown = min(max(log(value / 30) / log(18000.0 / 30), 0), 1)
                let x = left + (right - left) * shown
                var cursor = Path()
                cursor.move(to: CGPoint(x: x, y: 1))
                cursor.addLine(to: CGPoint(x: x, y: baseline + 1))
                context.stroke(cursor, with: .color(Theme.copper.opacity(0.28)), lineWidth: 6)
                context.stroke(cursor, with: .color(Color(rgb: 0xFFE5A2)), lineWidth: 1.1)
            }
            .frame(height: 22)
        }
        .accessibilityLabel("Filter cutoff")
        .accessibilityValue(value.formatted(.number.precision(.fractionLength(0))) + " hertz")
    }
}

private extension ParameterSpec {
    func renamed(_ title: String) -> Self {
        Self(name: title, range: range, initial: initial, unit: unit, exponential: exponential,
             integral: integral, options: options)
    }
}
