import SwiftUI

struct PanelFinish: View {
    let group: ModuleGroup

    var body: some View {
        let (top, bottom) = group.panel
        LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom)
            .overlay {
                Canvas { context, size in
                    for index in 0..<137 {
                        let y = Double(index * 149 % 257) / 257 * size.height
                        let start = Double(index * 31 % 81) / 81 * size.width
                        let end = min(start + Double(2 + index * 213 % 34), size.width)
                        var grain = Path()
                        grain.move(to: CGPoint(x: start, y: y))
                        grain.addLine(to: CGPoint(x: end, y: y))
                        let color: Color = index % 3 == 0 ? Theme.text.opacity(0.032) : .black.opacity(0.094)
                        context.stroke(grain, with: .color(color), lineWidth: 0.6)
                    }
                }
                .accessibilityHidden(true)
            }
    }
}
