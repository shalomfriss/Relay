import SwiftUI

struct StatusBar: View {
    let store: RackStore

    var body: some View {
        HStack(spacing: 14) {
            Button {
                if !store.isOnline { store.startAudio() }
            } label: {
                HStack(spacing: 7) {
                    Circle().fill(store.isOnline ? Theme.mint : Theme.copper)
                        .frame(width: 6, height: 6)
                        .shadow(color: (store.isOnline ? Theme.mint : Theme.copper).opacity(0.36), radius: 4)
                    Text(store.isOnline ? "AUDIOKIT  /  48 kHz" : "AUDIO OFFLINE · RETRY")
                        .foregroundStyle(store.isOnline ? Theme.secondary : Theme.copper)
                }
            }
            .buttonStyle(.plain)
            .disabled(store.isOnline)
            Text("MIDI \(store.midiCount == 0 ? "OFF" : "\(store.midiCount) IN")")
                .foregroundStyle(store.midiCount == 0 ? Theme.muted : Theme.mint)
            Spacer()
            if let notice = store.notice {
                Text(notice).foregroundStyle(Theme.copper)
            } else if let pending = store.pendingJack, let jack = store.patch.spec(for: pending) {
                Text("\(jack.name) SELECTED  ·  CHOOSE A \(pending.isOutput ? "DESTINATION" : "SOURCE")")
                    .foregroundStyle(Theme.copper)
            } else {
                Text("DRAG HEADERS TO MOVE  /  DRAG JACKS TO PATCH")
                    .foregroundStyle(Theme.muted)
            }
            Button {
                store.panic()
            } label: {
                Image(systemName: "exclamationmark.octagon").font(.system(size: 12))
                    .foregroundStyle(Theme.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("All notes off")
            .help("Stop transport and release all held notes")
        }
        .font(Theme.mono(10))
        .tracking(0.45)
        .padding(.horizontal, 23)
        .frame(height: 34)
        .background(Theme.bar)
        .overlay(alignment: .top) { Rectangle().fill(Theme.border).frame(height: 1) }
    }
}
