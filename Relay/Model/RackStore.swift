import AppKit
import Observation

@MainActor
@Observable
final class RackStore {
    private struct Session: Codable {
        let patch: Patch
        let factory: String?
    }

    private struct HeldNote: Equatable {
        let origin: UInt32
        let channel: UInt8
        let note: UInt8
        let velocity: UInt8
    }

    private static let sessionKey = "relay.active-patch"
    private let defaults: UserDefaults
    let audio = RackAudio()
    private let midi = MIDIInput()
    private var notes: [HeldNote] = []
    private var undoStack: [Session] = []
    private var redoStack: [Session] = []
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    @ObservationIgnored private var midiTask: Task<Void, Never>?
    @ObservationIgnored private var gestureStart: Session?

    private(set) var patch: Patch
    private(set) var factory: FactoryPatch?
    private(set) var isPlaying = false
    private(set) var isOnline = false
    private(set) var midiCount = 0
    private(set) var activeNote: UInt8?
    private(set) var revealModuleID: UUID?
    private(set) var rackResetID = UUID()
    var error: String?
    var notice: String?
    var pendingJack: Jack?
    var cableColor: CableColor?
    var showCables = true
    var showKeyboard = false
    var showLibrary = false
    var showSoundBuilder = false
    var showOpen = false
    var showSave = false
    var showHelp = false
    var showSidebar = true
    var keyboardOctave = 4

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }
    var hasKeyboard: Bool { patch.modules.contains { $0.kind == .keyboard } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.sessionKey),
           let session = try? JSONDecoder().decode(Session.self, from: data),
           let restored = try? session.patch.validated() {
            patch = restored
            factory = session.factory.flatMap(FactoryPatch.init(rawValue:))
        } else {
            factory = .copper
            patch = FactoryPatch.copper.make()
        }
    }

    deinit {
        midiTask?.cancel()
        saveTask?.cancel()
    }

    func start() {
        audio.apply(patch)
        audio.transport(running: isPlaying, bpm: patch.tempo)
        audio.onConfigurationChange = { [weak self] in
            self?.audio.stop()
            self?.startAudio()
        }
        startAudio()
        if midiTask == nil { startMIDI() }
    }

    private func startMIDI() {
        midi.onSourcesChanged = { [weak self] sources in
            guard let self else { return }
            midiCount = sources.count
            let previous = notes.last
            notes.removeAll { $0.origin != 0 && !sources.contains($0.origin) }
            if previous != notes.last { sendNote(released: previous?.note ?? 60) }
        }
        let (messages, continuation) = AsyncStream.makeStream(of: MIDIInput.Message.self,
                                                               bufferingPolicy: .bufferingNewest(1_024))
        midi.start(continuation: continuation)
        midiTask = Task { [weak self] in
            for await message in messages {
                guard let self else { break }
                switch message {
                case let .note(number, velocity, channel, source):
                    key(number, velocity: velocity, origin: source, channel: channel)
                case let .silence(channel, source):
                    releaseKeys(origin: source, channel: channel)
                }
            }
            self?.midiTask = nil
        }
    }

    func startAudio() {
        do {
            try audio.start()
            isOnline = audio.isRunning
        } catch {
            isOnline = false
            isPlaying = false
            audio.transport(running: false, bpm: patch.tempo)
            self.error = "The audio device could not start. " + error.localizedDescription
        }
    }

    func togglePlayback() { setPlayback(!isPlaying) }

    func setPlayback(_ playing: Bool) {
        if playing && !isOnline { startAudio() }
        isPlaying = playing && isOnline
        audio.transport(running: isPlaying, bpm: patch.tempo)
        if !playing { releaseKeys(origin: 0) }
    }

    func setTempo(_ tempo: Double) {
        guard tempo.isFinite else { return }
        let value = min(max(tempo.rounded(), 30), 300)
        guard patch.tempo != value else { return }
        checkpoint()
        patch.tempo = value
        audio.transport(running: isPlaying, bpm: value)
        scheduleSave()
    }

    func load(_ preset: FactoryPatch) {
        replace(with: preset.make(), factory: preset)
        if preset == .lead { showKeyboard = true }
    }

    func installSound(_ result: SoundGenerator.Result) {
        replace(with: result.patch, factory: nil)
        showKeyboard = hasKeyboard
        let hint = hasKeyboard ? "Play the keys" :
            patch.modules.contains { $0.kind == .clock } ? "Press Play" : "Sound is live"
        notice = result.engine.rawValue + " · " + hint
    }

    func importPatch(from url: URL) {
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        do {
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize
            if let size, size > 2_000_000 { throw PatchError.oversized }
            let data = try Data(contentsOf: url)
            replace(with: try JSONDecoder().decode(Patch.self, from: data).validated(), factory: nil)
            notice = "Patch opened"
        } catch {
            self.error = "Could not open the patch. " + error.localizedDescription
        }
    }

    func rename(_ name: String) {
        let title = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
        guard !title.isEmpty, title != patch.name else { return }
        checkpoint()
        patch.name = title
        factory = nil
        scheduleSave()
    }

    func add(_ kind: ModuleKind) {
        guard patch.modules.count < RelayModuleLimit else {
            notice = "The rack is full"
            return
        }
        checkpoint()
        let module = RackModule(kind)
        patch.modules.append(module)
        saveResolvedPositionsIfArranged()
        revealModuleID = module.id
        updated()
    }

    func remove(_ id: UUID) {
        guard let index = moduleIndex(id) else { return }
        checkpoint()
        patch.modules.remove(at: index)
        patch.cables.removeAll { $0.source.module == id || $0.target.module == id }
        if pendingJack?.module == id { pendingJack = nil }
        updated()
    }

    func duplicate(_ id: UUID) {
        guard let index = moduleIndex(id), patch.modules.count < RelayModuleLimit else { return }
        let module = patch.modules[index]
        let copy = RackModule(module.kind, values: module.values, sequence: module.sequence, drums: module.drums)
        checkpoint()
        patch.modules.insert(copy, at: index + 1)
        saveResolvedPositionsIfArranged()
        revealModuleID = copy.id
        updated()
    }

    func canMove(_ id: UUID, direction: Int) -> Bool {
        neighbor(of: id, direction: direction, in: RackLayout(patch.modules)) != nil
    }

    func move(_ id: UUID, direction: Int) {
        let layout = RackLayout(patch.modules)
        guard let target = neighbor(of: id, direction: direction, in: layout) else { return }
        place(id, at: target)
        revealModuleID = id
    }

    func place(_ id: UUID, at target: RackPosition) {
        let before = RackLayout(patch.modules)
        let after = before.moving(id, to: target)
        guard before.positions != after.positions else { return }
        checkpoint()
        setPositions(after.positions)
        scheduleSave()
    }

    private func saveResolvedPositionsIfArranged() {
        guard patch.modules.contains(where: { $0.position != nil }) else { return }
        setPositions(RackLayout(patch.modules).positions)
    }

    private func setPositions(_ positions: [UUID: RackPosition]) {
        var modules = patch.modules
        for index in modules.indices {
            modules[index].position = positions[modules[index].id]
        }
        patch.modules = modules
    }

    private func neighbor(of id: UUID, direction: Int, in layout: RackLayout) -> RackPosition? {
        let ordered = layout.orderedIDs
        guard let index = ordered.firstIndex(of: id), ordered.indices.contains(index + direction) else { return nil }
        return layout.positions[ordered[index + direction]]
    }

    func setParameter(_ id: UUID, index: Int, value: Double, record: Bool = true) {
        guard let module = moduleIndex(id), patch.modules[module].values.indices.contains(index) else { return }
        let parameter = patch.modules[module].kind.spec.parameters[index]
        let value = parameter.clamp(value)
        guard patch.modules[module].values[index] != value else { return }
        if record { checkpoint() }
        patch.modules[module].values[index] = value
        updated()
    }

    func setStep(_ id: UUID, index: Int, pitch: Int? = nil, gate: Bool? = nil, record: Bool = true) {
        guard let module = moduleIndex(id), let steps = patch.modules[module].sequence,
              steps.indices.contains(index) else { return }
        let old = steps[index]
        let step = SequenceStep(note: min(max(pitch ?? old.note, -24), 36), gate: gate ?? old.gate)
        guard step != old else { return }
        if record { checkpoint() }
        patch.modules[module].sequence?[index] = step
        updated()
    }

    func setDrumHit(_ id: UUID, lane: DrumLane, step: Int, velocity: Int) {
        guard let index = moduleIndex(id), var pattern = patch.modules[index].drums,
              (0..<DrumPattern.steps).contains(step), pattern.velocity(lane, step: step) != velocity else { return }
        pattern.set(velocity, lane: lane, step: step)
        checkpoint()
        patch.modules[index].drums = pattern
        updated()
    }

    func beginGesture() {
        if gestureStart == nil { gestureStart = session }
    }

    func endGesture() {
        guard let original = gestureStart else { return }
        gestureStart = nil
        if original.patch != patch { checkpoint(original) }
    }

    func choose(_ jack: Jack) {
        guard let origin = pendingJack else {
            notice = nil
            pendingJack = jack
            return
        }
        if origin == jack {
            pendingJack = nil
        } else if origin.isOutput == jack.isOutput {
            pendingJack = jack
        } else {
            connect(origin, jack)
        }
    }

    func compatible(_ a: Jack, _ b: Jack) -> Bool {
        patch.permits(source: a.isOutput ? a : b, target: a.isOutput ? b : a)
    }

    func connect(_ a: Jack, _ b: Jack) {
        let source = a.isOutput ? a : b
        let target = a.isOutput ? b : a
        guard patch.permits(source: source, target: target), let signal = patch.spec(for: source)?.signal else {
            notice = "Choose a compatible input and output"
            return
        }
        let color = cableColor ?? .standard(for: signal)
        let current = patch.cables.first { $0.target == target }
        if current?.source != source || current?.color != color {
            checkpoint()
            patch.cables.removeAll { $0.target == target }
            patch.cables.append(PatchCable(source: source, target: target, color: color))
            updated()
        }
        pendingJack = nil
        notice = nil
    }

    func connections(_ jack: Jack) -> [PatchCable] {
        patch.cables.filter { $0.source == jack || $0.target == jack }
    }

    func disconnect(_ jack: Jack) {
        guard patch.cables.contains(where: { $0.source == jack || $0.target == jack }) else { return }
        checkpoint()
        patch.cables.removeAll { $0.source == jack || $0.target == jack }
        updated()
    }

    func removeCable(_ id: UUID) {
        guard patch.cables.contains(where: { $0.id == id }) else { return }
        checkpoint()
        patch.cables.removeAll { $0.id == id }
        updated()
    }

    func recolor(_ jack: Jack, _ color: CableColor) {
        guard patch.cables.contains(where: { ($0.source == jack || $0.target == jack) && $0.color != color })
        else { return }
        checkpoint()
        for index in patch.cables.indices {
            if patch.cables[index].source == jack || patch.cables[index].target == jack {
                patch.cables[index].color = color
            }
        }
        scheduleSave()
    }

    func key(_ note: UInt8, velocity: UInt8, origin: UInt32 = 0, channel: UInt8 = 0) {
        notes.removeAll { $0.origin == origin && $0.channel == channel && $0.note == note }
        if velocity > 0 {
            notes.append(HeldNote(origin: origin, channel: channel, note: note, velocity: velocity))
        }
        sendNote(released: note)
    }

    func releaseKeys(origin: UInt32, channel: UInt8? = nil) {
        let previous = notes.last
        notes.removeAll { $0.origin == origin && (channel == nil || channel == $0.channel) }
        if previous != notes.last { sendNote(released: previous?.note ?? 60) }
    }

    func panic() {
        let last = notes.last?.note ?? 60
        notes.removeAll()
        sendNote(released: last)
        setPlayback(false)
    }

    func undo() {
        endGesture()
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(session)
        restore(previous)
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(session)
        restore(next)
    }

    func flushSession() {
        saveTask?.cancel()
        if let data = try? JSONEncoder().encode(session) {
            defaults.set(data, forKey: Self.sessionKey)
        }
    }

    private var session: Session { Session(patch: patch, factory: factory?.rawValue) }
    private func moduleIndex(_ id: UUID) -> Int? { patch.modules.firstIndex { $0.id == id } }

    private func sendNote(released: UInt8) {
        activeNote = notes.last?.note
        if let current = notes.last {
            audio.note(current.note, velocity: current.velocity)
        } else {
            audio.note(released, velocity: 0)
        }
    }

    private func checkpoint(_ captured: Session? = nil) {
        undoStack.append(captured ?? session)
        if undoStack.count > 80 { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    private func replace(with patch: Patch, factory: FactoryPatch?) {
        checkpoint()
        rackResetID = UUID()
        setPlayback(false)
        restore(Session(patch: patch, factory: factory?.rawValue))
    }

    private func restore(_ session: Session) {
        patch = session.patch
        factory = session.factory.flatMap(FactoryPatch.init(rawValue:))
        pendingJack = nil
        notice = nil
        audio.transport(running: isPlaying, bpm: patch.tempo)
        updated()
    }

    private func updated() {
        audio.apply(patch)
        scheduleSave()
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            self?.flushSession()
        }
    }
}
