import SwiftUI

struct StepCell: View {
    let index: Int
    let step: SequenceStep
    let enabled: Bool
    let playing: Bool
    let module: RackModule
    let store: RackStore
    @State private var dragPitch: Int?

    var body: some View {
        let ink = module.kind.spec.group.ink
        let note = noteName(60 + step.note + Int(module.values[1]))
        Button {
            store.setStep(module.id, index: index, gate: !step.gate)
        } label: {
            VStack(spacing: 3) {
                Text("\(index + 1)")
                    .font(Theme.mono(8))
                    .foregroundStyle(playing ? ink : Theme.muted)
                GeometryReader { proxy in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(LinearGradient(colors: [Theme.text, playing ? Theme.copper : Theme.brass],
                                             startPoint: .top, endPoint: .bottom))
                        .opacity(step.gate && enabled ? (playing ? 1 : 0.57) : 0.13)
                        .shadow(color: Theme.copper.opacity(playing && step.gate ? 0.72 : 0), radius: 4)
                        .frame(height: proxy.size.height * CGFloat(min(max((Double(step.note) + 28) / 70, 0.13), 1)))
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
                .padding(.horizontal, 3)
                Text(note)
                    .font(Theme.mono(8, .semibold))
                    .foregroundStyle(step.gate && enabled ? ink : Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
            }
            .padding(.vertical, 3)
            .padding(.horizontal, 2)
            .frame(maxWidth: .infinity)
            .background(ink.opacity(playing ? 0.21 : 0.065), in: .rect(cornerRadius: 3))
            .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(ink.opacity(playing ? 0.49 : 0.09)) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(DragGesture(minimumDistance: 4)
            .onChanged { drag in
                if dragPitch == nil {
                    dragPitch = step.note
                    store.beginGesture()
                }
                guard let dragPitch else { return }
                let offset = Int((-drag.translation.height / 4.5).rounded())
                store.setStep(module.id, index: index, pitch: dragPitch + offset, record: false)
            }
            .onEnded { _ in
                dragPitch = nil
                store.endGesture()
            }
        )
        .accessibilityLabel("Step \(index + 1)")
        .accessibilityValue("\(note), gate \(step.gate ? "on" : "off")")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: changePitch(1)
            case .decrement: changePitch(-1)
            @unknown default: break
            }
        }
        .help("Step \(index + 1) · \(note) · click for gate, drag for pitch")
        .contextMenu {
            Button("Semitone Up") { changePitch(1) }
            Button("Semitone Down") { changePitch(-1) }
            Button("Octave Up") { changePitch(12) }
            Button("Octave Down") { changePitch(-12) }
        }
    }

    private func changePitch(_ amount: Int) {
        store.setStep(module.id, index: index, pitch: step.note + amount)
    }
}
