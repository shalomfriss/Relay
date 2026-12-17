import Foundation

struct RackPosition: Codable, Hashable, Comparable, Sendable {
    let row: Int
    let column: Int

    static func < (left: Self, right: Self) -> Bool {
        (left.row, left.column) < (right.row, right.column)
    }
}

struct RackLayout {
    static let columns = 7
    static let rowLimit = 24

    private(set) var positions: [UUID: RackPosition] = [:]
    private var occupancy: [RackPosition: UUID] = [:]
    private let widths: [UUID: Int]

    var rowCount: Int { (positions.values.map(\.row).max() ?? 0) + 1 }
    var orderedIDs: [UUID] { positions.keys.sorted { positions[$0, default: .init(row: 0, column: 0)] <
                                                    positions[$1, default: .init(row: 0, column: 0)] } }

    init(_ modules: [RackModule]) {
        widths = Dictionary(uniqueKeysWithValues: modules.map { ($0.id, $0.kind.spec.width) })
        var awaitingPlacement: [UUID] = []
        for module in modules {
            if let position = module.position, isFree(position, for: module.id) {
                occupy(module.id, at: position)
            } else {
                awaitingPlacement.append(module.id)
            }
        }

        let arranged = modules.contains { $0.position != nil }
        var next = RackPosition(row: 0, column: 0)
        for id in awaitingPlacement {
            let width = widths[id, default: 1]
            if arranged {
                if let position = nearestFree(to: next, for: id) { occupy(id, at: position) }
            } else {
                if next.column + width > Self.columns {
                    next = RackPosition(row: next.row + 1, column: 0)
                }
                occupy(id, at: next)
                next = RackPosition(row: next.row, column: next.column + width)
            }
        }
    }

    func emptyBays(row: Int) -> [Range<Int>] {
        let filled = (0..<Self.columns).map { occupancy[RackPosition(row: row, column: $0)] != nil }
        var bays: [Range<Int>] = []
        var start = 0
        while start < filled.count {
            if filled[start] {
                start += 1
            } else {
                let end = filled[start...].firstIndex(of: true) ?? filled.count
                bays.append(start..<end)
                start = end
            }
        }
        return bays
    }

    func moving(_ id: UUID, to requested: RackPosition) -> Self {
        guard let old = positions[id], let width = widths[id],
              (0..<Self.rowLimit).contains(requested.row) else { return self }
        let target = RackPosition(row: requested.row, column: min(max(0, requested.column), Self.columns - width))
        guard target != old else { return self }

        var next = self
        let displaced = Set(cells(for: id, at: target).compactMap { occupancy[$0] }).subtracting([id])
        let collisions = displaced.compactMap { module in positions[module].map { (module, $0) } }
            .sorted { $0.1 < $1.1 }
        next.vacate(id)
        for (module, _) in collisions { next.vacate(module) }
        next.occupy(id, at: target)

        for (module, previous) in collisions {
            let preferredColumn = old.column + previous.column - target.column
            let vacancy = RackPosition(row: old.row, column: min(max(0, preferredColumn),
                                       Self.columns - widths[module, default: 1]))
            if next.isFree(vacancy, for: module) {
                next.occupy(module, at: vacancy)
            } else if let alternative = next.nearestFree(to: previous, for: module) {
                next.occupy(module, at: alternative)
            } else {
                return self
            }
        }
        return next
    }

    private func cells(for id: UUID, at position: RackPosition) -> [RackPosition] {
        (0..<widths[id, default: 1]).map { RackPosition(row: position.row, column: position.column + $0) }
    }

    private func isFree(_ position: RackPosition, for id: UUID) -> Bool {
        let width = widths[id, default: 1]
        guard (0..<Self.rowLimit).contains(position.row),
              (0...(Self.columns - width)).contains(position.column) else { return false }
        return cells(for: id, at: position).allSatisfy { occupancy[$0] == nil }
    }

    private func nearestFree(to origin: RackPosition, for id: UUID) -> RackPosition? {
        let maxColumn = Self.columns - widths[id, default: 1]
        let columns = (0...maxColumn).sorted {
            (abs($0 - origin.column), $0) < (abs($1 - origin.column), $1)
        }
        let rows = (0..<Self.rowLimit).sorted {
            (abs($0 - origin.row), $0) < (abs($1 - origin.row), $1)
        }
        for row in rows {
            for column in columns {
                let position = RackPosition(row: row, column: column)
                if isFree(position, for: id) { return position }
            }
        }
        return nil
    }

    private mutating func vacate(_ id: UUID) {
        guard let position = positions.removeValue(forKey: id) else { return }
        for cell in cells(for: id, at: position) { occupancy.removeValue(forKey: cell) }
    }

    private mutating func occupy(_ id: UUID, at position: RackPosition) {
        positions[id] = position
        for cell in cells(for: id, at: position) { occupancy[cell] = id }
    }
}
