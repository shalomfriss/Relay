import SwiftUI

struct RackPanelDrag {
    let id: UUID
    let span: Int
    let grab: CGPoint
    var pointer: CGPoint
    private(set) var lastMotion: Date
    private var sway: CGSize = .zero

    init(id: UUID, span: Int, origin: CGPoint, start: CGPoint, scroll: Double, date: Date) {
        self.id = id
        self.span = span
        grab = CGPoint(x: start.x - origin.x, y: start.y + scroll - origin.y)
        pointer = start
        lastMotion = date
    }

    mutating func update(_ pointer: CGPoint, at date: Date) {
        let previous = play(at: date)
        sway = CGSize(width: min(max(previous.width + (self.pointer.x - pointer.x) * 0.34, -24), 24),
                      height: min(max(previous.height + (self.pointer.y - pointer.y) * 0.32, -20), 20))
        self.pointer = pointer
        lastMotion = date
    }

    func origin(scroll: Double) -> CGPoint {
        CGPoint(x: pointer.x - grab.x, y: pointer.y + scroll - grab.y)
    }

    func play(at date: Date) -> CGSize {
        let decay = exp(-max(0, date.timeIntervalSince(lastMotion)) * 13)
        return CGSize(width: sway.width * decay, height: sway.height * decay)
    }
}

struct RackPanelSettle {
    let offsets: [UUID: CGSize]
    let draggedID: UUID
    let rows: Int
    let sway: CGSize
    let start: Date
    static let duration = 0.32

    func remaining(at date: Date) -> Double {
        let progress = min(max(date.timeIntervalSince(start) / Self.duration, 0), 1)
        return pow(1 - progress, 3)
    }
}
