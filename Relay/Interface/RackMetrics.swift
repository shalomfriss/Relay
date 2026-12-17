import SwiftUI

struct RackMetrics {
    let viewport: CGSize

    let spacing = 3.0
    let inset = 25.0
    var compact: Bool { viewport.height < 574 }
    var panelHeight: Double { compact ? 233 : 252 }
    var rowPitch: Double { 21 + panelHeight + 14 }
    var columnPitch: Double { (viewport.width - inset * 2 + spacing) / Double(RackLayout.columns) }

    func width(for span: Int) -> Double { columnPitch * Double(span) - spacing }

    func origin(_ position: RackPosition) -> CGPoint {
        CGPoint(x: inset + Double(position.column) * columnPitch, y: 21 + Double(position.row) * rowPitch)
    }

    func snapped(_ origin: CGPoint, span: Int, rows: Int) -> RackPosition {
        RackPosition(row: min(max(Int(((origin.y - 21) / rowPitch).rounded()), 0), rows - 1),
                     column: min(max(Int(((origin.x - inset) / columnPitch).rounded()), 0),
                                 RackLayout.columns - span))
    }

    func clamped(_ origin: CGPoint, span: Int, rows: Int) -> CGPoint {
        CGPoint(x: min(max(origin.x, inset), viewport.width - inset - width(for: span)),
                y: min(max(origin.y, 21), Double(rows) * rowPitch - 14 - panelHeight))
    }
}
