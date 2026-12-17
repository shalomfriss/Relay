import SwiftUI

struct RackRails: View {
    let store: RackStore
    let metrics: RackMetrics
    let layout: RackLayout
    let rows: Int
    let dragging: Bool

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { row in
                RackRail(index: row + 1, end: false).padding(.horizontal, 22)
                ZStack(alignment: .topLeading) {
                    ForEach(layout.emptyBays(row: row), id: \.lowerBound) { bay in
                        let width = metrics.width(for: bay.count)
                        let leading = metrics.inset + Double(bay.lowerBound) * metrics.columnPitch
                        EmptyBay(add: { store.showLibrary = true }, empty: store.patch.modules.isEmpty)
                            .frame(width: width, height: metrics.panelHeight)
                            .position(x: leading + width / 2, y: metrics.panelHeight / 2)
                            .allowsHitTesting(!dragging)
                            .accessibilityHidden(dragging)
                    }
                }
                .frame(width: metrics.viewport.width, height: metrics.panelHeight)
                RackRail(index: row + 1, end: true).padding(.horizontal, 22)
            }
        }
    }
}
