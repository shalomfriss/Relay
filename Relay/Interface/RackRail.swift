import SwiftUI

struct RackRail: View {
    let index: Int
    let end: Bool

    var body: some View {
        ZStack {
            LinearGradient(stops: [
                .init(color: Color(rgb: 0x786655), location: 0),
                .init(color: Color(rgb: 0x43392E), location: 0.13),
                .init(color: Color(rgb: 0x2B241D), location: 0.55),
                .init(color: Color(rgb: 0x4B4032), location: 0.92),
                .init(color: Color(rgb: 0x14100D), location: 1)
            ], startPoint: .top, endPoint: .bottom)
            Canvas { context, size in
                for index in 0..<23 {
                    let y = Double(index) / 22 * size.height
                    var grain = Path()
                    grain.move(to: CGPoint(x: Double((index * 413) % 81), y: y))
                    grain.addLine(to: CGPoint(x: size.width - Double((index * 221) % 122), y: y))
                    let shade: Color = index % 3 == 0 ? .black : .white
                    context.stroke(grain, with: .color(shade.opacity(index % 3 == 0 ? 0.26 : 0.06)), lineWidth: 0.55)
                }
            }
            if !end {
                HStack(spacing: 7) {
                    Fastener()
                    Text("RACK \(index.formatted(.number.precision(.integerLength(2))))")
                        .font(Theme.mono(8, .semibold)).tracking(1.0)
                        .foregroundStyle(Color(rgb: 0xE4CAA4))
                    Spacer()
                    Fastener()
                }
                .padding(.horizontal, 10)
            }
        }
        .overlay(alignment: end ? .bottom : .top) {
            Rectangle().fill(Theme.brass.opacity(0.49)).frame(height: 0.7)
        }
        .frame(height: end ? 14 : 21)
        .accessibilityHidden(true)
    }
}

private struct Fastener: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [Color(rgb: 0xCAB597), Color(rgb: 0x453A2B)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay { Circle().strokeBorder(.black.opacity(0.8), lineWidth: 0.7) }
                .shadow(color: .black, radius: 0.8, y: 0.4)
            Capsule().fill(.black.opacity(0.86)).frame(width: 4, height: 0.9).rotationEffect(.degrees(-33))
        }
        .frame(width: 8, height: 8)
    }
}
