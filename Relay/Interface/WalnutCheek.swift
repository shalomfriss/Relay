import SwiftUI

struct WalnutCheek: View {
    var mirrored = false

    var body: some View {
        Canvas { context, size in
            let colors = [Color(rgb: 0x2D150B), Color(rgb: 0x7D4328), Color(rgb: 0x59301D),
                          Color(rgb: 0x352013), Color(rgb: 0x180D08)]
            let surface = Path(CGRect(origin: .zero, size: size))
            context.fill(surface, with: .linearGradient(Gradient(colors: colors),
                                                        startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0)))
            for index in 0..<65 {
                let seed = Double(index) * 1.618
                let x = size.width * Double(index) / 64
                let offset = sin(seed * 5) * 85
                var fiber = Path()
                for step in 0...Int(ceil(size.height / 11)) {
                    let y = Double(step) * 11
                    let phase = (y + offset) * 0.017
                    let knot = 2.5 * exp(-pow((y - size.height * 0.37) / 44, 2))
                    let sweep = sin(phase + seed * 0.19) * (0.48 + 0.9 * sin(seed * 1.82)) + sin(phase * 0.38) * 0.85
                    let point = CGPoint(x: x + sweep + knot * sin(seed), y: y)
                    if step == 0 { fiber.move(to: point) } else { fiber.addLine(to: point) }
                }
                let color = index % 4 == 0 ? Color(rgb: 0xD7955E).opacity(0.36) : Color(rgb: 0x1F0A04).opacity(0.42)
                context.stroke(fiber, with: .color(color), lineWidth: index % 5 == 0 ? 0.86 : 0.37)
            }
        }
        .scaleEffect(x: mirrored ? -1 : 1, y: 1)
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Color(rgb: 0xC79764).opacity(0.30), lineWidth: 0.8)
        }
        .clipShape(.rect(cornerRadius: 8))
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
