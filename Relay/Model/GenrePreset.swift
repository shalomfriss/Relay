struct GenrePreset {
    enum Voice {
        case wobble, reese, liquid, beat, boomBap, sub, chords, acid, trance, garage, electro, metal
    }

    let name: String
    let tempo: Double
    let voice: Voice
    let rhythm: DrumPattern
    let notes: [Int]
    var rests: [Int] = []
    var kit: [Double] = [50, 0.18, 0.60, 0.053]
    var eighths = true
    var gateWidth = 0.53

    func make(title: String) -> Patch {
        let clock = RackModule(.clock, values: [gateWidth])
        let drums = RackModule(.drums, values: kit, drums: rhythm)
        let steps = notes.enumerated().map { SequenceStep(note: $0.element, gate: !rests.contains($0.offset)) }
        let sequence = RackModule(.sequencer, sequence: steps)
        var patch = Patch(name: title, tempo: tempo, modules: [clock, drums, sequence])
        patch.wire(clock, 1, drums, 0)
        patch.wire(clock, 2, drums, 1)
        patch.wire(clock, eighths ? 3 : 1, sequence, 0)
        patch.wire(clock, 2, sequence, 1)

        let sound = voice.make(in: &patch, sequence: sequence, clock: clock)
        let mix = patch.addVoiceModule(.mixer, values: mixSettings)
        patch.wire(drums, 0, mix, 0)
        patch.wire(drums, 1, mix, 1)
        patch.wire(drums, 2, mix, 2)
        patch.wire(sound, 0, mix, 3)

        let effect = masterEffect(in: &patch)
        if let effect { patch.wire(mix, 0, effect, 0) }
        let scope = patch.addVoiceModule(.scope, values: [0.048, 2.2])
        let output = patch.addVoiceModule(.output, values: [0.86, 0])
        patch.wire(effect ?? mix, 0, scope, 0)
        patch.wire(scope, 0, output, 0)
        if let effect { patch.wire(effect, 1, output, 1) }
        return patch
    }

    private var mixSettings: [Double] {
        switch voice {
        case .metal: [0.75, 0.66, 0.46, 0.92]
        case .boomBap, .beat: [0.90, 0.83, 0.38, 0.66]
        case .sub, .wobble, .reese: [0.81, 0.74, 0.40, 0.85]
        default: [0.80, 0.70, 0.43, 0.78]
        }
    }

    private func masterEffect(in patch: inout Patch) -> RackModule? {
        switch voice {
        case .trance:
            patch.addVoiceModule(.delay, values: [60 / tempo * 0.75, 0.48, 0.23, 1])
        case .liquid, .chords, .garage:
            patch.addVoiceModule(.reverb, values: [0.62, 0.61, 0.23])
        case .metal, .beat, .electro:
            patch.addVoiceModule(.reverb, values: [0.29, 0.73, 0.12])
        default:
            nil
        }
    }
}

extension Patch {
    mutating func addVoiceModule(_ kind: ModuleKind, values: [Double] = []) -> RackModule {
        let module = RackModule(kind, values: values)
        modules.append(module)
        return module
    }
}
