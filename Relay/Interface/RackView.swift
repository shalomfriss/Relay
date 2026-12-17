import SwiftUI

struct RackView: View {
    let store: RackStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sockets: [Jack: CGPoint] = [:]
    @State private var coordinates = RackCoordinates()
    @State private var scroll = ScrollPosition()
    @State private var scrollY = 0.0
    @State private var wireDrag: CableDrag?
    @State private var panelDrag: RackPanelDrag?
    @State private var settle: RackPanelSettle?
    @State private var frameDate = Date.now

    private var animating: Bool { !reduceMotion && (panelDrag != nil || settle != nil) }

    var body: some View {
        GeometryReader { viewport in
            let metrics = RackMetrics(viewport: viewport.size)
            let layout = RackLayout(store.patch.modules)
            ScrollView {
                let rows = visibleRows(layout)
                let origins = panelOrigins(layout, metrics: metrics, rows: rows, at: frameDate)
                RackSurface(
                    store: store, metrics: metrics, layout: layout, rows: rows, origins: origins,
                    drag: panelDrag, target: targetSlot(metrics: metrics, rows: rows),
                    sockets: sockets, wireDrag: wireDrag, motionModule: panelDrag?.id ?? settle?.draggedID,
                    sway: wireSway(at: frameDate),
                    moveChanged: { updatePanel($0, gesture: $1, layout: layout, metrics: metrics) },
                    moveEnded: { endPanel($0.id, pointer: coordinates.point(inViewport: $1.location),
                                          layout: layout, metrics: metrics) },
                    moveCancelled: { id in
                        if panelDrag?.id == id {
                            endPanel(id, pointer: nil, layout: layout, metrics: metrics)
                        }
                    },
                    wireChanged: { jack, point in
                        if let location = surfacePoint(point) { updateWire(jack, at: location, origins: origins) }
                    },
                    wireEnded: { jack, point in
                        if let location = surfacePoint(point) { endWire(jack, at: location, origins: origins) }
                    }
                )
                .onPreferenceChange(JackOffsets.self) { sockets = $0 }
                .padding(.bottom, 24)
            }
            .background { RackCoordinateReference(coordinates: coordinates).accessibilityHidden(true) }
            .scrollIndicators(.visible)
            .defaultScrollAnchor(.top)
            .scrollPosition($scroll)
            .onScrollGeometryChange(for: Double.self) { $0.visibleRect.minY } action: { _, offset in
                scrollY = offset
            }
            .onChange(of: store.revealModuleID) { _, id in
                guard let id, let position = layout.positions[id] else { return }
                reveal(position, metrics: metrics)
            }
            .onChange(of: store.rackResetID) {
                panelDrag = nil
                settle = nil
                wireDrag = nil
                scroll.scrollTo(edge: .top)
            }
            .task(id: panelDrag?.id) {
                guard let id = panelDrag?.id else { return }
                while !Task.isCancelled, panelDrag?.id == id {
                    autoScroll(metrics: metrics)
                    try? await Task.sleep(for: .milliseconds(17))
                }
            }
            .task(id: animating) {
                guard animating else { return }
                while !Task.isCancelled {
                    frameDate = .now
                    if let settle, settle.remaining(at: frameDate) == 0 { self.settle = nil }
                    try? await Task.sleep(for: .milliseconds(17))
                }
            }
        }
        .padding(.horizontal, 23)
    }

    private func visibleRows(_ layout: RackLayout) -> Int {
        let rows = layout.rowCount + (panelDrag != nil ? 1 : 0)
        return min(max(rows, settle?.rows ?? 0), RackLayout.rowLimit)
    }

    private func panelOrigins(_ layout: RackLayout, metrics: RackMetrics, rows: Int, at date: Date) -> [UUID: CGPoint] {
        let residual = settle?.remaining(at: date) ?? 0
        var origins: [UUID: CGPoint] = [:]
        for (id, slot) in layout.positions {
            let base = metrics.origin(slot)
            let offset = settle?.offsets[id] ?? .zero
            origins[id] = CGPoint(x: base.x + offset.width * residual, y: base.y + offset.height * residual)
        }
        if let panelDrag {
            origins[panelDrag.id] = metrics.clamped(panelDrag.origin(scroll: scrollY), span: panelDrag.span, rows: rows)
        }
        return origins
    }

    private func wireSway(at date: Date) -> CGSize {
        guard !reduceMotion else { return .zero }
        if let panelDrag { return panelDrag.play(at: date) }
        guard let settle else { return .zero }
        let remaining = settle.remaining(at: date)
        return CGSize(width: settle.sway.width * remaining, height: settle.sway.height * remaining)
    }

    private func targetSlot(metrics: RackMetrics, rows: Int) -> RackPosition? {
        guard let panelDrag, isOverRack(panelDrag.pointer, rows: rows, metrics: metrics) else { return nil }
        return metrics.snapped(panelDrag.origin(scroll: scrollY), span: panelDrag.span, rows: rows)
    }

    private func updatePanel(_ module: RackModule, gesture: RackPointer, layout: RackLayout, metrics: RackMetrics) {
        guard let start = coordinates.point(inViewport: gesture.start),
              let location = coordinates.point(inViewport: gesture.location) else { return }
        let now = Date.now
        frameDate = now
        if panelDrag == nil {
            let origins = panelOrigins(layout, metrics: metrics, rows: visibleRows(layout), at: now)
            guard let origin = origins[module.id] else { return }
            panelDrag = RackPanelDrag(id: module.id, span: module.kind.spec.width, origin: origin,
                                      start: start, scroll: scrollY, date: now)
            wireDrag = nil
            store.pendingJack = nil
            store.notice = nil
        }
        guard panelDrag?.id == module.id else { return }
        panelDrag?.update(location, at: now)
    }

    private func endPanel(_ id: UUID, pointer: CGPoint?, layout: RackLayout, metrics: RackMetrics) {
        guard var drag = panelDrag, drag.id == id else { return }
        let date = Date.now
        frameDate = date
        let rows = visibleRows(layout)
        if let pointer { drag.update(pointer, at: date) }
        panelDrag = drag
        let last = panelOrigins(layout, metrics: metrics, rows: rows, at: date)
        let target = pointer.flatMap { isOverRack($0, rows: rows, metrics: metrics)
            ? metrics.snapped(drag.origin(scroll: scrollY), span: drag.span, rows: rows) : nil }
        if let target { store.place(id, at: target) }

        let next = RackLayout(store.patch.modules)
        var offsets: [UUID: CGSize] = [:]
        for (id, slot) in next.positions {
            let base = metrics.origin(slot)
            guard let previous = last[id], previous != base else { continue }
            offsets[id] = CGSize(width: previous.x - base.x, height: previous.y - base.y)
        }
        if !reduceMotion {
            let panelTop = Double(last[id]?.y ?? 21)
            let movedRows = Int(ceil((panelTop + metrics.panelHeight + 14) / metrics.rowPitch))
            let animatedRows = max(next.rowCount, movedRows)
            settle = RackPanelSettle(offsets: offsets, draggedID: id, rows: animatedRows,
                                    sway: drag.play(at: date), start: date)
        }
        panelDrag = nil
    }

    private func isOverRack(_ pointer: CGPoint, rows: Int, metrics: RackMetrics) -> Bool {
        pointer.x >= 0 && pointer.x <= metrics.viewport.width &&
            pointer.y >= 0 && pointer.y <= min(metrics.viewport.height, Double(rows) * metrics.rowPitch - scrollY)
    }

    private func autoScroll(metrics: RackMetrics) {
        guard let drag = panelDrag, (0...metrics.viewport.width).contains(drag.pointer.x) else { return }
        let edge = 38.0
        let top = max(0, 1 - drag.pointer.y / edge)
        let bottom = max(0, 1 - (metrics.viewport.height - drag.pointer.y) / edge)
        let velocity = min(max(bottom - top, -1), 1) * 13
        if abs(velocity) > 0.6 {
            scroll.scrollTo(y: max(0, scrollY + velocity))
        }
    }

    private func reveal(_ slot: RackPosition, metrics: RackMetrics) {
        let top = Double(slot.row) * metrics.rowPitch
        let bottom = top + metrics.rowPitch
        if top < scrollY {
            scroll.scrollTo(y: top)
        } else if bottom > scrollY + metrics.viewport.height {
            scroll.scrollTo(y: max(0, bottom - metrics.viewport.height + 12))
        }
    }

    private func surfacePoint(_ windowPoint: CGPoint) -> CGPoint? {
        coordinates.point(inViewport: windowPoint).map { CGPoint(x: $0.x, y: $0.y + scrollY) }
    }

    private func updateWire(_ source: Jack, at location: CGPoint, origins: [UUID: CGPoint]) {
        guard panelDrag == nil else { return }
        if wireDrag?.origin != source {
            store.pendingJack = source
            store.notice = nil
        }
        let destination = wireTarget(at: location, from: source, origins: origins)
        let color = store.cableColor ?? .standard(for: store.patch.spec(for: source)?.signal ?? .audio)
        wireDrag = CableDrag(origin: source, location: destination?.point ?? location,
                             color: color, snapped: destination != nil)
    }

    private func endWire(_ source: Jack, at location: CGPoint, origins: [UUID: CGPoint]) {
        if let destination = wireTarget(at: location, from: source, origins: origins) {
            store.connect(source, destination.jack)
        } else {
            store.pendingJack = nil
        }
        wireDrag = nil
    }

    private func wireTarget(at location: CGPoint, from source: Jack,
                            origins: [UUID: CGPoint]) -> (jack: Jack, point: CGPoint)? {
        var closest: (jack: Jack, point: CGPoint, distance: CGFloat)?
        for (jack, point) in RackSurface.socketPositions(sockets, origins: origins) {
            let dx = abs(point.x - location.x)
            let dy = abs(point.y - location.y)
            let distance = hypot(dx, dy)
            if dx <= 15, dy <= 15, distance < (closest?.distance ?? .infinity), store.compatible(source, jack) {
                closest = (jack, point, distance)
            }
        }
        return closest.map { ($0.jack, $0.point) }
    }
}
