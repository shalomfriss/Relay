import SwiftUI

struct ModuleDisplay: View {
    let module: RackModule
    let store: RackStore

    var body: some View {
        Group {
            switch module.kind {
            case .drums:
                DrumGrid(module: module, store: store)
            case .sequencer:
                StepDisplay(module: module, store: store)
            case .scope:
                ScopeDisplay(module: module, store: store)
            case .output:
                OutputDisplay(audio: store.audio)
            case .clock:
                ClockDisplay(module: module, store: store)
            case .keyboard:
                KeyboardSignalDisplay(note: store.activeNote, showKeys: { store.showKeyboard.toggle() })
            default:
                ModuleDiagram(module: module, connectedShape: connectedShape)
            }
        }
        .background {
            RoundedRectangle(cornerRadius: 5)
                .fill(LinearGradient(colors: [Color(rgb: 0x0E0D09), Theme.screen, Color(rgb: 0x161009)],
                                     startPoint: .top, endPoint: .bottom))
                .shadow(color: .black.opacity(0.68), radius: 1.2, x: 0, y: 1)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.brass.opacity(0.21), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .clipShape(.rect(cornerRadius: 5))
    }

    private var connectedShape: Int {
        store.patch.cables.first { $0.source.module == module.id }?.source.index ??
            (module.kind == .oscillator ? 2 : 0)
    }
}

private struct ClockDisplay: View {
    let module: RackModule
    let store: RackStore

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 24)) { _ in
            let pulse = store.isPlaying && store.audio.activity(module.id) > 0.5
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(store.patch.tempo, format: .number.precision(.fractionLength(0)))
                        .font(Theme.mono(24, .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color(rgb: 0xE2BA83))
                    Text("BPM")
                        .font(Theme.mono(8, .semibold))
                        .foregroundStyle(Theme.muted)
                    Spacer(minLength: 2)
                    Circle()
                        .fill(Color(rgb: 0xE2BA83).opacity(pulse ? 1 : 0.21))
                        .frame(width: 5, height: 5)
                        .shadow(color: Theme.copper.opacity(pulse ? 0.8 : 0), radius: 4)
                }
                Text(store.isPlaying ? "RUNNING" : "STOPPED")
                    .font(Theme.mono(8)).tracking(1)
                    .foregroundStyle(Theme.secondary)
            }
            .padding(.horizontal, 9)
        }
        .accessibilityLabel("Clock, \(Int(store.patch.tempo)) BPM, \(store.isPlaying ? "running" : "stopped")")
    }
}

private struct KeyboardSignalDisplay: View {
    let note: UInt8?
    let showKeys: () -> Void

    var body: some View {
        Button(action: showKeys) {
            VStack(spacing: 5) {
                Image(systemName: "pianokeys")
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.mint)
                Text(note.map { noteName(Int($0)) } ?? "OPEN KEYBOARD")
                    .font(Theme.mono(9, .semibold))
                    .foregroundStyle(Theme.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Toggle keyboard")
    }
}

func noteName(_ midi: Int) -> String {
    let names = ["C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B"]
    return names[(midi % 12 + 12) % 12] + String(midi / 12 - 1)
}
