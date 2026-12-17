import SwiftUI

struct SignalLegend: View {
    var body: some View {
        HStack(spacing: 12) {
            ForEach([SignalKind.audio, .cv, .gate], id: \.self) { signal in
                HStack(spacing: 4) {
                    Capsule()
                        .fill(CableColor.standard(for: signal).paint)
                        .frame(width: 9, height: 3)
                        .accessibilityHidden(true)
                    Text(signal.rawValue)
                        .font(Theme.mono(10))
                        .foregroundStyle(Theme.secondary)
                }
            }
        }
    }
}
