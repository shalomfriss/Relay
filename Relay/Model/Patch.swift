import Foundation

struct SequenceStep: Codable, Equatable, Sendable {
    var note: Int
    var gate = true
    static let melody = [0, 7, 12, 3, 0, 10, 7, 3].map { SequenceStep(note: $0) }
}

struct RackModule: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let kind: ModuleKind
    var values: [Double]
    var sequence: [SequenceStep]?
    var position: RackPosition?
    var drums: DrumPattern?

    init(_ kind: ModuleKind, id: UUID = UUID(), values: [Double] = [],
         sequence: [SequenceStep]? = nil, position: RackPosition? = nil, drums: DrumPattern? = nil) {
        self.id = id
        self.kind = kind
        self.values = kind.spec.parameters.enumerated().map { index, parameter in
            parameter.clamp(values.indices.contains(index) ? values[index] : parameter.initial)
        }
        self.sequence = kind == .sequencer ? Self.cleanSteps(sequence) : nil
        self.position = position
        self.drums = kind == .drums ? (drums ?? .standard) : nil
    }

    private static func cleanSteps(_ steps: [SequenceStep]?) -> [SequenceStep] {
        guard let steps else { return SequenceStep.melody }
        return (0..<Int(RelayStepCount)).map { index in
            guard steps.indices.contains(index) else { return SequenceStep.melody[index] }
            return SequenceStep(note: min(max(steps[index].note, -24), 36), gate: steps[index].gate)
        }
    }
}

struct Jack: Hashable, Codable, Equatable, Sendable {
    let module: UUID
    let index: Int
    let isOutput: Bool
}

enum CableColor: String, CaseIterable, Codable, Equatable, Sendable {
    case copper, aqua, lilac, ochre, rose, ivory

    static func standard(for signal: SignalKind) -> Self {
        switch signal {
        case .audio: .copper
        case .cv: .aqua
        case .gate: .lilac
        }
    }
}

struct PatchCable: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    let source: Jack
    let target: Jack
    var color: CableColor
}

struct Patch: Codable, Equatable, Sendable {
    var version = 1
    var name: String
    var tempo: Double = 108
    var modules: [RackModule]
    var cables: [PatchCable] = []

    func spec(for jack: Jack) -> PortSpec? {
        guard let module = modules.first(where: { $0.id == jack.module }) else { return nil }
        let ports = jack.isOutput ? module.kind.spec.outputs : module.kind.spec.inputs
        return ports.indices.contains(jack.index) ? ports[jack.index] : nil
    }

    func permits(source: Jack, target: Jack) -> Bool {
        guard source.isOutput, !target.isOutput,
              let output = spec(for: source), let input = spec(for: target) else { return false }
        return output.signal.connects(to: input.signal)
    }

    func validated() throws -> Self {
        guard version == 1 else { throw PatchError.unsupportedVersion }
        var seenModules = Set<UUID>()
        var normalized = modules.filter { seenModules.insert($0.id).inserted }
            .prefix(Int(RelayModuleLimit)).map {
                RackModule($0.kind, id: $0.id, values: $0.values, sequence: $0.sequence,
                           position: $0.position, drums: $0.drums)
            }
        if normalized.contains(where: { $0.position != nil }) {
            let positions = RackLayout(normalized).positions
            for index in normalized.indices { normalized[index].position = positions[normalized[index].id] }
        }
        let title = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
        var result = Patch(name: title.isEmpty ? "Untitled Patch" : title,
                           tempo: tempo.isFinite ? min(max(tempo, 30), 300) : 108,
                           modules: normalized)
        var inputs = Set<Jack>()
        var cableIDs = Set<UUID>()
        result.cables = cables.filter {
            result.permits(source: $0.source, target: $0.target) &&
                !inputs.contains($0.target) && cableIDs.insert($0.id).inserted &&
                inputs.insert($0.target).inserted
        }
        return result
    }
}

enum PatchError: LocalizedError {
    case unsupportedVersion
    case oversized

    var errorDescription: String? {
        switch self {
        case .unsupportedVersion: "This patch uses a newer file format."
        case .oversized: "The patch file exceeds 2 MB."
        }
    }
}
