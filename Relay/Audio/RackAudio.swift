import AudioKit
import AVFoundation
import Foundation

@MainActor
final class RackAudio {
    private struct Slot {
        let index: Int32
        let identity: UInt64
        let kind: ModuleKind
    }

    private let core = RenderCore()
    private var slots: [UUID: Slot] = [:]
    private var nextIdentity: UInt64 = 0
    private(set) var engine: AudioEngine?
    private var configurationObserver: (any NSObjectProtocol)?
    private var configurationID: UUID?
    var onConfigurationChange: (() -> Void)?

    var isRunning: Bool { engine?.avEngine.isRunning == true }

    func makeEngine(forHardware: Bool) -> AudioEngine {
        let engine = AudioEngine()
        let source = RackSource(core: core)
        let deviceRate = forHardware ? engine.avEngine.outputNode.inputFormat(forBus: 0).sampleRate : 0
        engine.outputAudioFormat = deviceRate > 0
            ? AVAudioFormat(standardFormatWithSampleRate: deviceRate, channels: 2)
            : source.outputFormat
        let mixer = Mixer(source, name: "Relay stereo bus")
        mixer.outputFormat = source.outputFormat
        engine.output = mixer
        return engine
    }

    func start() throws {
        if isRunning { return }
        stop()
        let newEngine = makeEngine(forHardware: true)
        try newEngine.start()
        engine = newEngine
        let configurationID = UUID()
        self.configurationID = configurationID
        configurationObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: newEngine.avEngine, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.configurationID == configurationID else { return }
                self.onConfigurationChange?()
            }
        }
    }

    func stop() {
        configurationID = nil
        if let configurationObserver {
            NotificationCenter.default.removeObserver(configurationObserver)
            self.configurationObserver = nil
        }
        engine?.stop()
        engine = nil
    }

    func apply(_ patch: Patch) {
        let active = Dictionary(uniqueKeysWithValues: patch.modules.map { ($0.id, $0.kind) })
        slots = slots.filter { active[$0.key] == $0.value.kind }
        let occupied = Set(slots.values.map(\.index))
        var freeSlots = (0..<Int32(RelayModuleLimit)).filter { !occupied.contains($0) }.makeIterator()

        relay_begin(core.handle)
        for module in patch.modules {
            if slots[module.id] == nil, let index = freeSlots.next() {
                nextIdentity &+= 1
                slots[module.id] = Slot(index: index, identity: nextIdentity, kind: module.kind)
            }
            guard let slot = slots[module.id] else { continue }
            relay_module(core.handle, slot.index, module.kind.dspKind, slot.identity, module.kind.spec.smoothMask)
            for (index, value) in module.values.enumerated() {
                relay_parameter(core.handle, slot.index, Int32(index), Float(value))
            }
            for (index, step) in (module.sequence ?? []).enumerated() {
                relay_step(core.handle, slot.index, Int32(index), Int32(step.note), step.gate ? 1 : 0)
            }
            if let pattern = module.drums {
                for lane in DrumLane.allCases {
                    relay_pattern(core.handle, slot.index, Int32(lane.rawValue),
                                  pattern.hitMask(lane), pattern.accentMask(lane))
                }
            }
        }

        for cable in patch.cables {
            guard let source = slots[cable.source.module], let target = slots[cable.target.module] else { continue }
            relay_route(core.handle, target.index, Int32(cable.target.index), source.index, Int32(cable.source.index))
        }
        relay_publish(core.handle)
    }

    func transport(running: Bool, bpm: Double) {
        relay_transport(core.handle, running ? 1 : 0, Float(bpm))
    }

    func note(_ number: UInt8, velocity: UInt8) {
        relay_note(core.handle, Int32(number), Int32(velocity))
    }

    func peak(_ channel: Int32) -> Float { relay_peak(core.handle, channel) }

    func activity(_ id: UUID) -> Float {
        guard let slot = slots[id] else { return 0 }
        return relay_activity(core.handle, slot.index)
    }

    func playhead(_ id: UUID) -> Int {
        guard let slot = slots[id] else { return -1 }
        return Int(relay_playhead(core.handle, slot.index))
    }

    func scope(_ id: UUID) -> [Float] {
        guard let slot = slots[id] else { return [] }
        var samples = [Float](repeating: 0, count: Int(RelayScopeCount))
        relay_read_scope(core.handle, slot.index, &samples, Int32(RelayScopeCount))
        return samples
    }
}
