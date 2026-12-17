import SwiftUI

enum CableCurve {
    static func controls(from source: CGPoint, to target: CGPoint, groove: Int, sway: CGSize) -> (CGPoint, CGPoint) {
        let dx = target.x - source.x
        let dy = target.y - source.y
        let bias = Double(groove) * 3
        let sag = max(source.y, target.y) + min(20, 7 + abs(dx) * 0.036) + bias
        let orientation = min(max((abs(dy) - 30) / 68, 0), 1)
        let blend = orientation * orientation * (3 - 2 * orientation)

        let startY = sag + (source.y + dy * (0.50 + bias * 0.012) - sag) * blend
        let endY = sag + (target.y - dy * (0.42 + bias * 0.012) - sag) * blend
        return (CGPoint(x: source.x + dx * 0.07 * (1 - blend) + sway.width, y: startY + sway.height),
                CGPoint(x: target.x - dx * 0.07 * (1 - blend) + sway.width, y: endY + sway.height))
    }
}
