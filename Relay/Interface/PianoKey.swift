import SwiftUI

struct PianoKey: View {
    let store: RackStore
    let note: UInt8
    let shortcut: String
    let dark: Bool
    @State private var pressedNote: UInt8?

    var body: some View {
        let active = store.activeNote == note
        VStack {
            Spacer(minLength: 0)
            Text(shortcut)
                .font(Theme.mono(8, .semibold))
                .foregroundStyle(dark && !active ? Theme.secondary : Theme.ink.opacity(0.72))
                .padding(.bottom, 5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            let colors: [Color] = active ? [Theme.copper, Color(rgb: 0xDC8D50)] :
                dark ? [Color(rgb: 0x39332A), Color(rgb: 0x13100D), Color(rgb: 0x332820)] :
                [Color(rgb: 0xC6A784), Color(rgb: 0xF4E2BC), Color(rgb: 0xD9BC96)]
            UnevenRoundedRectangle(bottomLeadingRadius: 4, bottomTrailingRadius: 4)
                .fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
                .overlay {
                    UnevenRoundedRectangle(bottomLeadingRadius: 4, bottomTrailingRadius: 4)
                        .strokeBorder(dark ? Theme.brass.opacity(0.31) : Theme.text.opacity(0.61), lineWidth: 1)
                }
        }
        .shadow(color: .black.opacity(dark ? 0.8 : 0.25), radius: 2, y: 2)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in
                if pressedNote == nil {
                    pressedNote = note
                    store.key(note, velocity: 98, channel: 1)
                }
            }
            .onEnded { _ in
                if let pressedNote { store.key(pressedNote, velocity: 0, channel: 1) }
                pressedNote = nil
            }
        )
        .accessibilityLabel(noteName(Int(note)))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            store.key(note, velocity: 98, channel: 1)
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(250))
                store.key(note, velocity: 0, channel: 1)
            }
        }
    }
}
