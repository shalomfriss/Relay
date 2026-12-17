import AppKit
import SwiftUI

@MainActor
final class RackCoordinates {
    fileprivate weak var viewport: NSView?

    func point(inViewport windowPoint: CGPoint) -> CGPoint? {
        viewport?.convert(windowPoint, from: nil)
    }
}

struct RackCoordinateReference: NSViewRepresentable {
    let coordinates: RackCoordinates

    func makeNSView(context: Context) -> NSView {
        let view = Reference(frame: .zero)
        coordinates.viewport = view
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        coordinates.viewport = view
    }

    private final class Reference: NSView {
        override var isFlipped: Bool { true }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
}
