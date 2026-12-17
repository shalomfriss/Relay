import SwiftUI

struct RelayMark: View {
    var body: some View {
        Canvas { context, size in
            let points: [CGPoint] = [CGPoint(x: 0.08, y: 0.73), CGPoint(x: 0.30, y: 0.73),
                CGPoint(x: 0.46, y: 0.26), CGPoint(x: 0.61, y: 0.73),
                CGPoint(x: 0.75, y: 0.42), CGPoint(x: 0.92, y: 0.42)]
            var path = Path()
            for (index, point) in points.enumerated() {
                let actual = CGPoint(x: point.x * size.width, y: point.y * size.height)
                if index == 0 { path.move(to: actual) } else { path.addLine(to: actual) }
            }
            context.stroke(path, with: .color(Theme.ink),
                           style: StrokeStyle(lineWidth: size.width * 0.103, lineCap: .round, lineJoin: .round))
        }
        .padding(5)
        .frame(width: 31, height: 31)
        .background(Theme.copper, in: .rect(cornerRadius: 7))
        .accessibilityHidden(true)
    }
}
