import SwiftUI

struct TempoControl: View {
    let store: RackStore
    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 6) {
            TextField("Tempo", text: $draft)
                .textFieldStyle(.plain)
                .font(Theme.mono(15, .semibold))
                .multilineTextAlignment(.trailing)
                .foregroundStyle(Theme.copper)
                .frame(width: 32)
                .focused($focused)
                .onSubmit { commit() }
                .onChange(of: focused) { _, editing in
                    if !editing { commit() }
                }
                .onChange(of: store.patch.tempo, initial: true) { _, tempo in
                    if !focused { draft = Int(tempo).formatted() }
                }
                .accessibilityLabel("Tempo in beats per minute")
            Text("BPM")
                .font(Theme.mono(10)).foregroundStyle(Theme.muted)
                .accessibilityHidden(true)
            Stepper("Tempo", onIncrement: { store.setTempo(store.patch.tempo + 1) },
                    onDecrement: { store.setTempo(store.patch.tempo - 1) })
                .labelsHidden()
                .controlSize(.mini)
                .help("Adjust tempo by one BPM")
        }
        .padding(.horizontal, 9)
        .frame(height: 32)
        .background(Color.black.opacity(0.28), in: .rect(cornerRadius: 6))
        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.border) }
    }

    private func commit() {
        if let value = Double(draft) { store.setTempo(value) }
        draft = Int(store.patch.tempo).formatted()
        focused = false
    }
}
