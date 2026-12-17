import SwiftUI

struct TransportBar: View {
    let store: RackStore
    var openPatch: () -> Void
    var savePatch: () -> Void

    var body: some View {
        ZStack {
            HStack(spacing: 8) {
                Button(action: store.togglePlayback) {
                    Image(systemName: store.isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 15)
                }
                .buttonStyle(RackControlStyle(selected: store.isPlaying, prominent: !store.isPlaying))
                .accessibilityLabel(store.isPlaying ? "Stop" : "Play")
                .help(store.isPlaying ? "Stop transport · Space" : "Play transport · Space")
                TempoControl(store: store)
            }
            HStack(spacing: 10) {
                RelayMark()
                Text("RELAY")
                    .font(.system(size: 18, weight: .black, design: .monospaced))
                    .tracking(2.6)
                    .foregroundStyle(Theme.text)
                Rectangle().fill(Theme.border).frame(width: 1, height: 21).padding(.horizontal, 5)
                Text("MODULAR SYNTHESIZER")
                    .font(Theme.mono(10)).tracking(1.4)
                    .foregroundStyle(Theme.muted)
                Spacer()
                Button(action: openPatch) {
                    Image(systemName: "folder").frame(width: 15)
                }
                .buttonStyle(RackControlStyle())
                .help("Open patch · ⌘O")
                .accessibilityLabel("Open patch")
                Button(action: savePatch) {
                    Image(systemName: "square.and.arrow.down").frame(width: 15)
                }
                .buttonStyle(RackControlStyle())
                .help("Save patch · ⌘S")
                .accessibilityLabel("Save patch")
                Button {
                    store.showSoundBuilder = true
                } label: {
                    Label("Build a Sound", systemImage: "sparkles")
                }
                .buttonStyle(RackControlStyle(selected: true))
                .help("Describe a sound and build its patch · ⇧⌘B")
                Button {
                    store.showLibrary = true
                } label: {
                    Label("Add Module", systemImage: "plus")
                }
                .buttonStyle(RackControlStyle(prominent: true))
                .help("Open the module library · ⌘L")
            }
            .padding(.leading, 84)
            .padding(.trailing, 23)
        }
        .frame(height: 64)
        .background(Theme.bar)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.border).frame(height: 1) }
    }
}
