import XCTest
@testable import Relay

@MainActor
final class RackEditingTests: XCTestCase {
    func testLayoutMovePersistsWithoutChangingSignalPath() throws {
        let suite = "relay.layout." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = RackStore(defaults: defaults)
        store.load(.copper)
        let before = store.patch
        let layout = RackLayout(before.modules)
        let sequence = before.modules[1].id
        let target = RackPosition(row: 3, column: 4)

        store.place(sequence, at: target)
        let placed = RackLayout(store.patch.modules)
        XCTAssertEqual(placed.positions[sequence], target)
        XCTAssertEqual(placed.emptyBays(row: 3), [0..<4, 6..<7])
        XCTAssertEqual(store.patch.cables, before.cables)
        XCTAssertEqual(store.patch.modules.map(\.id), before.modules.map(\.id))
        XCTAssertEqual(placed.positions[before.modules[2].id], layout.positions[before.modules[2].id])

        store.undo()
        XCTAssertEqual(store.patch, before)
        store.redo()
        XCTAssertEqual(RackLayout(store.patch.modules).positions[sequence], target)
        store.flushSession()
        XCTAssertEqual(RackStore(defaults: defaults).patch, store.patch)
    }

    func testWideModuleTakesTargetAndFindsRoomForDisplacedModules() throws {
        let wide = RackModule(.scope, position: RackPosition(row: 0, column: 0))
        let a = RackModule(.filter, position: RackPosition(row: 1, column: 4))
        let b = RackModule(.noise, position: RackPosition(row: 1, column: 5))
        let modules = [wide, a, b]
        let target = RackPosition(row: 1, column: 4)
        let moved = RackLayout(modules).moving(wide.id, to: target)

        XCTAssertEqual(moved.positions[wide.id], target)
        XCTAssertEqual(moved.positions[a.id], RackPosition(row: 0, column: 0))
        XCTAssertEqual(moved.positions[b.id], RackPosition(row: 0, column: 1))
        XCTAssertEqual(moved.emptyBays(row: 1), [0..<4, 6..<7])
        let outside = RackPosition(row: RackLayout.rowLimit, column: 0)
        XCTAssertEqual(moved.moving(wide.id, to: outside).positions, moved.positions)
    }

    func testCableFollowsMovingPanelAndCurveDoesNotSnapAtFormerThreshold() throws {
        let socket = Jack(module: UUID(), index: 0, isOutput: true)
        let local = [socket: CGPoint(x: 18, y: 220)]
        let start = CGPoint(x: 100, y: 40)
        let finish = CGPoint(x: 324, y: 112)
        XCTAssertEqual(RackSurface.socketPositions(local, origins: [socket.module: start])[socket],
                       CGPoint(x: 118, y: 260))
        XCTAssertEqual(RackSurface.socketPositions(local, origins: [socket.module: finish])[socket],
                       CGPoint(x: 342, y: 332))
        let before = CableCurve.controls(from: .zero, to: CGPoint(x: 400, y: 63.9), groove: 1, sway: .zero)
        let after = CableCurve.controls(from: .zero, to: CGPoint(x: 400, y: 64.1), groove: 1, sway: .zero)
        XCTAssertEqual(before.0.y, after.0.y, accuracy: 0.6)
        XCTAssertEqual(before.1.y, after.1.y, accuracy: 0.6)
    }

    func testPatchingFanOutReplacementAndUndo() throws {
        let suite = "relay.edit." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = RackStore(defaults: defaults)
        store.load(.empty)
        store.add(.oscillator)
        store.add(.oscillator)
        store.add(.scope)
        store.add(.clock)
        let modules = store.patch.modules
        let output = Jack(module: modules[0].id, index: 0, isOutput: false)
        let first = Jack(module: modules[1].id, index: 2, isOutput: true)
        let second = Jack(module: modules[2].id, index: 3, isOutput: true)
        let scope = Jack(module: modules[3].id, index: 0, isOutput: false)
        let gate = Jack(module: modules[4].id, index: 0, isOutput: true)

        store.choose(first)
        store.choose(output)
        store.choose(first)
        store.choose(scope)
        XCTAssertEqual(store.connections(first).count, 2)

        store.connect(gate, output)
        XCTAssertEqual(store.connections(output).first?.source, first)
        store.connect(second, output)
        XCTAssertEqual(store.connections(output).first?.source, second)
        XCTAssertEqual(store.connections(first).count, 1)

        store.undo()
        XCTAssertEqual(store.connections(output).first?.source, first)
        store.redo()
        XCTAssertEqual(store.connections(output).first?.source, second)

        store.beginGesture()
        store.setParameter(modules[1].id, index: 0, value: 0, record: false)
        store.setParameter(modules[1].id, index: 0, value: 1, record: false)
        store.endGesture()
        store.undo()
        XCTAssertEqual(store.patch.modules[1].values[0], -1)
        store.redo()
        XCTAssertEqual(store.patch.modules[1].values[0], 1)

        store.rename("Custom Circuit")
        store.flushSession()
        let reloaded = RackStore(defaults: defaults)
        XCTAssertEqual(reloaded.patch, store.patch)
        XCTAssertNil(reloaded.factory)
    }
}
