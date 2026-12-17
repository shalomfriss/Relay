import AppKit
import SwiftUI

struct RackPointer {
    let start: CGPoint
    let location: CGPoint
}

/// Keeps the mouse captured when the rack view under it moves or redraws.
struct RackDragRegion: NSViewRepresentable {
    var showsGrabCursor = false
    var click: (() -> Void)?
    let changed: (RackPointer) -> Void
    let ended: (RackPointer) -> Void
    var cancelled: (() -> Void)?

    func makeNSView(context: Context) -> Region { Region() }

    func updateNSView(_ view: Region, context: Context) {
        view.showsGrabCursor = showsGrabCursor
        view.click = click
        view.changed = changed
        view.ended = ended
        view.cancelled = cancelled
    }

    final class Region: NSView {
        var showsGrabCursor = false
        var click: (() -> Void)?
        var changed: ((RackPointer) -> Void)?
        var ended: ((RackPointer) -> Void)?
        var cancelled: (() -> Void)?
        private var start: CGPoint?
        private var dragged = false

        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        override func hitTest(_ point: NSPoint) -> NSView? {
            switch NSApp.currentEvent?.type {
            case .rightMouseDown, .rightMouseUp, .rightMouseDragged, .otherMouseDown, .scrollWheel:
                nil
            case .leftMouseDown where NSApp.currentEvent?.modifierFlags.contains(.control) == true:
                nil
            default:
                super.hitTest(point)
            }
        }

        override func resetCursorRects() {
            if showsGrabCursor { addCursorRect(bounds, cursor: .openHand) }
        }

        override func mouseDown(with event: NSEvent) {
            start = event.locationInWindow
            dragged = false
        }

        override func mouseDragged(with event: NSEvent) {
            guard let start else { return }
            let location = event.locationInWindow
            guard dragged || hypot(location.x - start.x, location.y - start.y) >= 3 else { return }
            if !dragged, showsGrabCursor { NSCursor.closedHand.set() }
            dragged = true
            changed?(RackPointer(start: start, location: location))
        }

        override func mouseUp(with event: NSEvent) {
            guard let start else { return }
            defer {
                self.start = nil
                dragged = false
                if showsGrabCursor {
                    let underPointer = bounds.contains(convert(event.locationInWindow, from: nil))
                    (underPointer ? NSCursor.openHand : NSCursor.arrow).set()
                }
            }
            if dragged {
                ended?(RackPointer(start: start, location: event.locationInWindow))
            } else if !dragged, bounds.contains(convert(event.locationInWindow, from: nil)) {
                click?()
            }
        }

        override func viewWillMove(toWindow newWindow: NSWindow?) {
            if newWindow == nil, dragged {
                let cancel = cancelled
                Task { @MainActor in cancel?() }
            }
            if newWindow == nil {
                start = nil
                dragged = false
            }
            super.viewWillMove(toWindow: newWindow)
        }

    }
}
