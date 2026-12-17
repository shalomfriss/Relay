import SwiftUI

struct JackSocket: View {
    let accent: Color
    let plugged: Bool
    let lit: Bool
    let output: Bool

    var body: some View {
        ZStack {
            Circle().fill(.black.opacity(0.86))
                .shadow(color: .black.opacity(0.85), radius: 1.5, y: 1)
            Circle().fill(
                LinearGradient(colors: [lit ? accent : Color(rgb: 0xE1C5A0),
                                        Color(rgb: 0x77614C), Color(rgb: 0xC3A784)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .overlay { Circle().strokeBorder(Theme.text.opacity(0.33), lineWidth: 0.6) }
            .padding(1)
            Circle().fill(plugged ? accent.opacity(0.92) :
                            output ? Color(rgb: 0x69513B) : Color(rgb: 0x423327))
                .overlay { Circle().strokeBorder(Theme.ink.opacity(0.93), lineWidth: 0.8) }
            .padding(3)
            Circle().fill(plugged ? accent.opacity(0.72) : Color(rgb: 0x100D0B))
                .shadow(color: .black, radius: 1, y: -1)
                .padding(5)
            if lit {
                Circle().strokeBorder(accent, lineWidth: 1.2)
                    .shadow(color: accent.opacity(0.65), radius: 2.6)
            }
        }
        .accessibilityHidden(true)
    }
}
