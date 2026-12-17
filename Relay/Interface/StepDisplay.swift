import SwiftUI

struct StepDisplay: View {
    let module: RackModule
    let store: RackStore

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 30)) { _ in
            let playhead = store.audio.playhead(module.id)
            let active = store.isPlaying || store.audio.activity(module.id) > 0.5
            let length = Int(module.values[0])
            let steps = module.sequence ?? []
            HStack(spacing: 3) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    StepCell(index: index, step: step, enabled: index < length,
                             playing: active && playhead == index, module: module, store: store)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
        }
    }
}
