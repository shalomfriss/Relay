import SwiftUI

struct PresetRow: View {
    let preset: FactoryPatch
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: preset.icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(selected ? Theme.copper : Theme.muted)
                    .frame(width: 23)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(preset.rawValue)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(selected ? Theme.text : Theme.secondary)
                    Text(preset.detail)
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
                if selected {
                    Circle().fill(Theme.copper).frame(width: 5, height: 5)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 50)
            .background(selected ? Theme.copper.opacity(0.10) : .white.opacity(hovering ? 0.045 : 0),
                        in: .rect(cornerRadius: 7))
            .overlay {
                RoundedRectangle(cornerRadius: 7)
                    .strokeBorder(selected ? Theme.copper.opacity(0.35) : .clear)
            }
            .contentShape(.rect(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityHint(preset.detail)
    }
}
