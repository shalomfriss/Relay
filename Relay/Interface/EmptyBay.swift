import SwiftUI

struct EmptyBay: View {
    let add: () -> Void
    let empty: Bool

    var body: some View {
        Button(action: add) {
            ZStack {
                Color(rgb: 0x151618)
                Canvas { context, size in
                    var pattern = Path()
                    for x in stride(from: -size.height, through: size.width, by: 10) {
                        pattern.move(to: CGPoint(x: x, y: size.height))
                        pattern.addLine(to: CGPoint(x: x + size.height, y: 0))
                    }
                    context.stroke(pattern, with: .color(.white.opacity(0.026)), lineWidth: 0.7)
                }
                VStack(spacing: 7) {
                    Image(systemName: "plus")
                        .font(.system(size: 15, weight: .medium))
                    if empty {
                        Text("Add a module").font(.system(size: 12, weight: .medium))
                    }
                }
                .foregroundStyle(Theme.muted)
            }
            .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(.white.opacity(0.10), style: StrokeStyle(dash: [3, 4])) }
            .clipShape(.rect(cornerRadius: 4))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add module")
        .help("Add module")
    }
}
