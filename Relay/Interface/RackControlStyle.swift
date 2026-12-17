import SwiftUI

struct RackControlStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    var selected = false
    var prominent = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(prominent ? Theme.ink : selected ? Theme.copper : Theme.secondary)
            .padding(.horizontal, 11)
            .frame(minHeight: 32)
            .background {
                let colors: [Color] = prominent
                    ? [Color(rgb: 0xFFD69C), Theme.copper, Color(rgb: 0xC36B31)]
                    : [Color(rgb: 0x372E24), Color(rgb: 0x211A15), Color(rgb: 0x241B15)]
                RoundedRectangle(cornerRadius: 5)
                    .fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
                    .brightness(configuration.isPressed ? -0.075 : 0)
                    .shadow(color: .black.opacity(0.58), radius: 1.1, y: 1.7)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 5)
                    .strokeBorder(prominent ? Theme.text.opacity(0.61) :
                                    selected ? Theme.copper.opacity(0.50) : Theme.border)
            }
            .opacity(enabled ? 1 : 0.48)
            .contentShape(.rect(cornerRadius: 6))
    }
}
