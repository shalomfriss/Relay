import SwiftUI

struct DrumGrid: View {
    let module: RackModule
    let store: RackStore

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 30)) { _ in
            let step = store.audio.playhead(module.id)
            if let pattern = module.drums {
                VStack(spacing: 3) {
                    ForEach(DrumLane.allCases) { lane in
                        HStack(spacing: 3) {
                            Text(lane.code)
                                .font(Theme.mono(8, .semibold))
                                .foregroundStyle(lane.tint)
                                .frame(width: 9)
                                .accessibilityHidden(true)
                            ForEach(0..<DrumPattern.steps, id: \.self) { index in
                                DrumPad(lane: lane, index: index, velocity: pattern.velocity(lane, step: index),
                                        active: store.isPlaying && step == index) { velocity in
                                    store.setDrumHit(module.id, lane: lane, step: index, velocity: velocity)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 5)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Drum pattern")
    }
}

private struct DrumPad: View {
    let lane: DrumLane
    let index: Int
    let velocity: Int
    let active: Bool
    let edit: (Int) -> Void

    var body: some View {
        let ink = lane.tint
        Button {
            edit(NSEvent.modifierFlags.contains(.shift) ? (velocity == 2 ? 1 : 2) : (velocity > 0 ? 0 : 1))
        } label: {
            RoundedRectangle(cornerRadius: 2)
                .fill(ink.opacity(velocity == 2 ? 0.91 : velocity == 1 ? 0.49 : index % 4 == 0 ? 0.16 : 0.055))
                .overlay {
                    RoundedRectangle(cornerRadius: 2)
                        .strokeBorder(active ? Theme.text.opacity(0.94) : ink.opacity(0.10), lineWidth: 1)
                }
                .overlay(alignment: .topTrailing) {
                    if velocity == 2 {
                        Circle().fill(Theme.ink).frame(width: 2.5, height: 2.5).padding(2)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(lane.label) step \(index + 1)")
        .accessibilityValue(velocity == 2 ? "Accented" : velocity == 1 ? "On" : "Off")
        .help("\(lane.label) \(index + 1) · click for hit, Shift-click for accent")
        .contextMenu {
            Button("Set Hit") { edit(1) }
            Button("Accent Hit") { edit(2) }
            Button("Clear Hit") { edit(0) }
        }
    }
}

private extension DrumLane {
    var tint: Color {
        switch self {
        case .kick: Theme.copper
        case .snare: Theme.lilac
        case .hat: Theme.mint
        }
    }
}
