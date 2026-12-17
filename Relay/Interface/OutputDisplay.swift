import SwiftUI

struct OutputDisplay: View {
    let audio: RackAudio

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 28)) { _ in
            let left = audio.peak(0)
            let right = audio.peak(1)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("STEREO")
                    Spacer()
                    Text("dBFS")
                }
                .foregroundStyle(Theme.mint)
                .font(Theme.mono(8, .semibold)).tracking(0.6)
                LevelStrip(channel: "L", level: left)
                LevelStrip(channel: "R", level: right)
            }
            .padding(.horizontal, 8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Stereo output levels")
            .accessibilityValue("Left \(decibels(left)), right \(decibels(right)) decibels")
        }
    }

    private func decibels(_ level: Float) -> Int {
        Int(max(-60, 20 * log10(max(level, 0.001))).rounded())
    }
}

private struct LevelStrip: View {
    let channel: String
    let level: Float

    var body: some View {
        let decibels = 20 * log10(max(level, 0.001))
        let lit = min(max(Int((decibels + 46) / 46 * 14), 0), 14)
        HStack(spacing: 4) {
            Text(channel).font(Theme.mono(8, .medium)).foregroundStyle(Theme.muted)
            HStack(spacing: 2) {
                ForEach(0..<14, id: \.self) { index in
                    let color = index >= 12 ? Theme.copper : index >= 9 ? Color(rgb: 0xD6CE81) : Theme.mint
                    RoundedRectangle(cornerRadius: 1)
                        .fill(color.opacity(index < lit ? 0.93 : 0.16))
                        .frame(height: 7)
                }
            }
        }
    }
}
