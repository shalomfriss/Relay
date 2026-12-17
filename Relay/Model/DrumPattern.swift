enum DrumLane: Int, CaseIterable, Identifiable, Sendable {
    case kick, snare, hat
    var id: Self { self }

    var label: String {
        switch self {
        case .kick: "Kick"
        case .snare: "Snare"
        case .hat: "Hat"
        }
    }

    var code: String {
        switch self {
        case .kick: "K"
        case .snare: "S"
        case .hat: "H"
        }
    }
}

struct DrumPattern: Codable, Equatable, Sendable {
    static let steps = 16

    private var kicks: UInt16
    private var snares: UInt16
    private var hats: UInt16
    private var kickAccents: UInt16
    private var snareAccents: UInt16
    private var hatAccents: UInt16

    static let standard = Self(kick: [0, 4, 8, 12], snare: [4, 12], hat: [2, 6, 10, 14],
                               accents: ([0, 8], [4, 12], [6, 14]))

    init(kick: [Int], snare: [Int], hat: [Int], accents: ([Int], [Int], [Int]) = ([], [], [])) {
        kicks = Self.mask(kick)
        snares = Self.mask(snare)
        hats = Self.mask(hat)
        kickAccents = Self.mask(accents.0) & kicks
        snareAccents = Self.mask(accents.1) & snares
        hatAccents = Self.mask(accents.2) & hats
    }

    func hitMask(_ lane: DrumLane) -> UInt16 { self[keyPath: masks(lane).0] }
    func accentMask(_ lane: DrumLane) -> UInt16 { self[keyPath: masks(lane).1] & hitMask(lane) }

    func velocity(_ lane: DrumLane, step: Int) -> Int {
        let mask = Self.mask([step])
        if hitMask(lane) & mask == 0 { return 0 }
        return accentMask(lane) & mask == 0 ? 1 : 2
    }

    mutating func set(_ velocity: Int, lane: DrumLane, step: Int) {
        let mask = Self.mask([step])
        let (hits, accents) = masks(lane)
        if velocity > 0 { self[keyPath: hits] |= mask }
        else { self[keyPath: hits] &= ~mask }
        if velocity > 1 { self[keyPath: accents] |= mask }
        else { self[keyPath: accents] &= ~mask }
    }

    private func masks(_ lane: DrumLane) -> (WritableKeyPath<Self, UInt16>, WritableKeyPath<Self, UInt16>) {
        switch lane {
        case .kick: (\.kicks, \.kickAccents)
        case .snare: (\.snares, \.snareAccents)
        case .hat: (\.hats, \.hatAccents)
        }
    }

    private static func mask(_ steps: [Int]) -> UInt16 {
        steps.reduce(0) { result, step in
            (0..<Self.steps).contains(step) ? result | (1 << step) : result
        }
    }
}
