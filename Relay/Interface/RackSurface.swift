import SwiftUI

struct RackSurface: View {
    let store: RackStore
    let metrics: RackMetrics
    let layout: RackLayout
    let rows: Int
    let origins: [UUID: CGPoint]
    let drag: RackPanelDrag?
    let target: RackPosition?
    let sockets: [Jack: CGPoint]
    let wireDrag: CableDrag?
    let motionModule: UUID?
    let sway: CGSize
    let moveChanged: (RackModule, RackPointer) -> Void
    let moveEnded: (RackModule, RackPointer) -> Void
    let moveCancelled: (UUID) -> Void
    let wireChanged: (Jack, CGPoint) -> Void
    let wireEnded: (Jack, CGPoint) -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            RackRails(store: store, metrics: metrics, layout: layout, rows: rows, dragging: drag != nil)
            ForEach(panels) { panel in
                let width = metrics.width(for: panel.module.kind.spec.width)
                let origin = origins[panel.id] ?? .zero
                let moving = drag?.id == panel.id
                ModulePanel(store: store, module: panel.module, code: panel.code, compact: metrics.compact,
                            lifted: moving, moveChanged: moveChanged, moveEnded: moveEnded, moveCancelled: moveCancelled,
                            dragChanged: wireChanged, dragEnded: wireEnded)
                    .frame(width: width, height: metrics.panelHeight)
                    .overlayPreferenceValue(JackCenters.self) { anchors in
                        GeometryReader { local in
                            Color.clear.preference(key: JackOffsets.self, value: anchors.mapValues { local[$0] })
                        }
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    }
                    .position(x: origin.x + width / 2, y: origin.y + metrics.panelHeight / 2)
                    .zIndex(moving ? 2 : 0)
            }
            if let target, let drag {
                let origin = metrics.origin(target)
                let width = metrics.width(for: drag.span)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.copper.opacity(0.16))
                    .overlay {
                        RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(Theme.copper, style: StrokeStyle(lineWidth: 1.6, dash: [5, 3]))
                    }
                    .frame(width: width, height: metrics.panelHeight)
                    .position(x: origin.x + width / 2, y: origin.y + metrics.panelHeight / 2)
                    .zIndex(1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            CableOverlay(cables: store.patch.cables, positions: Self.socketPositions(sockets, origins: origins),
                         drag: wireDrag, pending: store.pendingJack, showCables: store.showCables,
                         motionModule: motionModule, sway: sway)
                .zIndex(3)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .frame(width: metrics.viewport.width, height: Double(rows) * metrics.rowPitch)
        .background(Color(rgb: 0x101113), in: .rect(cornerRadius: 10))
        .overlay(alignment: .leading) { WalnutCheek().frame(width: 18).padding(3) }
        .overlay(alignment: .trailing) { WalnutCheek(mirrored: true).frame(width: 18).padding(3) }
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Theme.brass.opacity(0.49), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .clipShape(.rect(cornerRadius: 12))
        .shadow(color: .black.opacity(0.65), radius: 12, x: 0, y: 5)
    }

    static func socketPositions(_ sockets: [Jack: CGPoint], origins: [UUID: CGPoint]) -> [Jack: CGPoint] {
        var positions: [Jack: CGPoint] = [:]
        positions.reserveCapacity(sockets.count)
        for (jack, local) in sockets {
            if let origin = origins[jack.module] {
                positions[jack] = CGPoint(x: origin.x + local.x, y: origin.y + local.y)
            }
        }
        return positions
    }

    private var panels: [Panel] {
        var ordinal: [ModuleKind: Int] = [:]
        let byType = Dictionary(grouping: store.patch.modules, by: \.kind)
        return store.patch.modules.map { module in
            let count = ordinal[module.kind, default: 0] + 1
            ordinal[module.kind] = count
            let suffix = byType[module.kind, default: []].count > 1 ? " \(count)" : ""
            return Panel(module: module, code: module.kind.spec.code + suffix)
        }
    }

    private struct Panel: Identifiable {
        let module: RackModule
        let code: String
        var id: UUID { module.id }
    }
}
