import AppKit
import SwiftUI

struct ComputerKeyboard: NSViewRepresentable {
    let store: RackStore

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        context.coordinator.start(view)
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(store: store) }

    static func dismantleNSView(_ view: NSView, coordinator: Coordinator) {
        coordinator.stop()
    }

    @MainActor
    final class Coordinator {
        private let store: RackStore
        private var monitor: Any?
        private var held: [UInt16: UInt8] = [:]
        private static let keys: [UInt16: Int] = [
            0: 0, 13: 1, 1: 2, 14: 3, 2: 4, 3: 5, 17: 6,
            5: 7, 16: 8, 4: 9, 32: 10, 38: 11, 40: 12
        ]

        init(store: RackStore) {
            self.store = store
        }

        func start(_ view: NSView) {
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self, weak view] event in
                guard let self, let window = view?.window else { return event }
                return self.handle(event, in: window)
            }
        }

        func stop() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            release()
        }

        private func handle(_ event: NSEvent, in window: NSWindow) -> NSEvent? {
            let code = event.keyCode
            if event.type == .keyUp {
                guard let note = held.removeValue(forKey: code) else { return event }
                store.key(note, velocity: 0)
                return nil
            }
            guard event.window === window, window.attachedSheet == nil,
                  !(window.firstResponder is NSTextView),
                  event.modifierFlags.intersection([.command, .option, .control]).isEmpty else { return event }
            if code == 53, store.pendingJack != nil {
                store.pendingJack = nil
                return nil
            }
            if code == 49 {
                if !event.isARepeat { store.togglePlayback() }
                return nil
            }
            guard store.hasKeyboard else { return event }
            if code == 6 || code == 7 {
                if !event.isARepeat { store.keyboardOctave = min(max(store.keyboardOctave + (code == 6 ? -1 : 1), 1), 8) }
                return nil
            }
            guard let interval = Self.keys[code] else { return event }
            if !event.isARepeat {
                let note = UInt8((store.keyboardOctave + 1) * 12 + interval)
                held[code] = note
                store.key(note, velocity: 99)
            }
            return nil
        }

        private func release() {
            held.removeAll()
            store.releaseKeys(origin: 0)
        }
    }
}
