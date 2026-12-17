import SwiftUI

struct KeyboardDock: View {
    let store: RackStore

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("PERFORMANCE").font(Theme.mono(9, .semibold)).tracking(0.9).foregroundStyle(Theme.muted)
                HStack(spacing: 6) {
                    Button {
                        store.keyboardOctave = max(1, store.keyboardOctave - 1)
                    } label: { Image(systemName: "minus") }
                    .buttonStyle(RackControlStyle())
                    .accessibilityLabel("Octave down")
                    Text("C\(store.keyboardOctave)")
                        .font(Theme.mono(12, .semibold)).foregroundStyle(Theme.text)
                    Button {
                        store.keyboardOctave = min(8, store.keyboardOctave + 1)
                    } label: { Image(systemName: "plus") }
                    .buttonStyle(RackControlStyle())
                    .accessibilityLabel("Octave up")
                }
            }
            PerformanceKeys(store: store)
                .frame(maxWidth: .infinity)
            VStack(alignment: .trailing, spacing: 5) {
                if store.hasKeyboard {
                    Text("A–K  PLAY  /  Z–X  OCTAVE")
                        .font(Theme.mono(9)).foregroundStyle(Theme.muted)
                } else {
                    Button("Add MIDI to CV", systemImage: "plus") { store.add(.keyboard) }
                        .buttonStyle(RackControlStyle())
                    Text("Patch pitch and gate to a voice")
                        .font(.system(size: 10)).foregroundStyle(Theme.muted)
                }
            }
        }
        .padding(.horizontal, 23).padding(.vertical, 9)
        .frame(height: 95)
        .background(Theme.bar)
        .overlay(alignment: .top) { Rectangle().fill(Theme.border).frame(height: 1) }
        .onDisappear { store.releaseKeys(origin: 0) }
    }
}

private struct PerformanceKeys: View {
    let store: RackStore
    private let whiteKeys = [0, 2, 4, 5, 7, 9, 11, 12]
    private let blackKeys = [1, 3, 6, 8, 10]
    private let blackLocations = [1, 2, 4, 5, 6]
    private let shortcuts = ["A", "W", "S", "E", "D", "F", "T", "G", "Y", "H", "U", "J", "K"]

    var body: some View {
        GeometryReader { area in
            let width = area.size.width / 8
            HStack(spacing: 1) {
                ForEach(whiteKeys, id: \.self) { interval in
                    key(interval, dark: false)
                }
            }
            ForEach(Array(blackKeys.enumerated()), id: \.offset) { index, interval in
                key(interval, dark: true)
                    .frame(width: width * 0.54, height: area.size.height * 0.60)
                    .position(x: Double(blackLocations[index]) * width, y: area.size.height * 0.30)
            }
        }
        .background(.black, in: .rect(cornerRadius: 5))
        .clipShape(.rect(cornerRadius: 5))
        .accessibilityLabel("Performance keyboard")
    }

    private func key(_ interval: Int, dark: Bool) -> some View {
        PianoKey(store: store, note: UInt8((store.keyboardOctave + 1) * 12 + interval),
                 shortcut: shortcuts[interval], dark: dark)
    }
}
