extension GenrePreset.Voice {
    func make(in patch: inout Patch, sequence: RackModule, clock: RackModule) -> RackModule {
        switch self {
        case .metal:
            let root = pluck(in: &patch, sequence: sequence, values: [-2, 0, 0.22, 0.99])
            let fifth = pluck(in: &patch, sequence: sequence, values: [-2, 7, 0.18, 0.88])
            let mix = patch.addVoiceModule(.mixer, values: [0.85, 0.72, 0, 0])
            patch.wire(root, 0, mix, 0)
            patch.wire(fifth, 0, mix, 1)
            let drive = patch.addVoiceModule(.drive, values: [11, 1, 0])
            let cabinet = patch.addVoiceModule(.filter, values: [3260, 0.31, 0, 0.42])
            patch.wire(mix, 0, drive, 0)
            patch.wire(drive, 0, cabinet, 0)
            return cabinet
        case .boomBap:
            let bass = oscillator(in: &patch, sequence: sequence, values: [-2, 0, 0.50])
            let env = envelope(in: &patch, sequence: sequence, values: [0.006, 0.16, 0.48, 0.24])
            let amp = amplifier(in: &patch, source: bass, port: 0, envelope: env)
            let keys = pluck(in: &patch, sequence: sequence, values: [0, 7, 0.78, 0.33])
            let mix = patch.addVoiceModule(.mixer, values: [0.76, 0.54, 0, 0])
            patch.wire(amp, 0, mix, 0)
            patch.wire(keys, 0, mix, 1)
            let tape = patch.addVoiceModule(.drive, values: [2.6, 0.66, 0])
            patch.wire(mix, 0, tape, 0)
            return tape
        case .sub:
            let osc = oscillator(in: &patch, sequence: sequence, values: [-2, 0, 0.5, 0.17])
            let pitch = envelope(in: &patch, sequence: sequence, values: [0.001, 0.028, 0, 0.04])
            patch.wire(pitch, 0, osc, 1)
            let env = envelope(in: &patch, sequence: sequence, values: [0.002, 0.27, 0.73, 0.30])
            let amp = amplifier(in: &patch, source: osc, port: 0, envelope: env)
            let drive = patch.addVoiceModule(.drive, values: [3.4, 0.52, 0])
            patch.wire(amp, 0, drive, 0)
            return drive
        case .chords, .liquid, .garage, .trance:
            return chordVoice(in: &patch, sequence: sequence)
        case .wobble, .reese, .beat, .acid, .electro:
            return filterVoice(in: &patch, sequence: sequence, clock: clock)
        }
    }

    private func chordVoice(in patch: inout Patch, sequence: RackModule) -> RackModule {
        let plucked = self == .garage || self == .liquid
        let root = oscillator(in: &patch, sequence: sequence, values: [-2, 0, 0.5])
        let middle = plucked
            ? pluck(in: &patch, sequence: sequence, values: [0, 3, self == .liquid ? 1.05 : 0.62, 0.70])
            : oscillator(in: &patch, sequence: sequence, values: [0, 3, 0.40])
        let top = plucked
            ? pluck(in: &patch, sequence: sequence, values: [0, 7, 0.91, 0.73])
            : oscillator(in: &patch, sequence: sequence, values: [0, 7.09, 0.6])
        let mixer = patch.addVoiceModule(.mixer, values: self == .trance ? [0.37, 0.64, 0.56, 0] :
                                            plucked ? [0.67, 1, 0.95, 0] : [0.59, 0.73, 0.70, 0])
        patch.wire(root, 0, mixer, 0)
        patch.wire(middle, plucked ? 0 : self == .trance ? 2 : 3, mixer, 1)
        patch.wire(top, plucked ? 0 : self == .trance ? 2 : 1, mixer, 2)

        let cutoff: Double = self == .trance ? 2330 : self == .garage ? 1630 : 1320
        let filter = patch.addVoiceModule(.filter, values: [cutoff, 0.32, 0.26, 0.12])
        let env = envelope(in: &patch, sequence: sequence,
                           values: self == .trance ? [0.003, 0.11, 0.13, 0.16] : [0.009, 0.18, 0.37, 0.21])
        patch.wire(mixer, 0, filter, 0)
        patch.wire(env, 0, filter, 1)
        return amplifier(in: &patch, source: filter, port: 0, envelope: env)
    }

    private func filterVoice(in patch: inout Patch, sequence: RackModule, clock: RackModule) -> RackModule {
        let osc = oscillator(in: &patch, sequence: sequence, values: [-2, 0, self == .acid ? 0.48 : 0.37])
        let other = oscillator(in: &patch, sequence: sequence,
                               values: self == .reese ? [-2, 0.15, 0.46] : [-1, -0.07, 0.32])
        let mix = patch.addVoiceModule(.mixer, values: [0.87, self == .acid ? 0.34 : 0.70, 0, 0])
        patch.wire(osc, self == .electro ? 3 : 2, mix, 0)
        patch.wire(other, self == .wobble ? 3 : self == .reese ? 2 : 1, mix, 1)

        let cutoff: [Double]
        let contour: [Double]
        switch self {
        case .wobble:
            cutoff = [1030, 0.70, 0.82, 0.45]
            contour = [0.004, 0.14, 0.85, 0.14]
        case .reese:
            cutoff = [791, 0.59, 0.56, 0.46]
            contour = [0.010, 0.19, 0.82, 0.17]
        case .acid:
            cutoff = [440, 0.84, 0.87, 0.32]
            contour = [0.003, 0.071, 0.18, 0.097]
        case .beat:
            cutoff = [1480, 0.42, 0.46, 0.62]
            contour = [0.003, 0.103, 0.57, 0.15]
        default:
            cutoff = [1010, 0.50, 0.59, 0.3]
            contour = [0.004, 0.12, 0.34, 0.11]
        }

        let filter = patch.addVoiceModule(.filter, values: cutoff)
        let env = envelope(in: &patch, sequence: sequence, values: contour)
        patch.wire(mix, 0, filter, 0)
        if self == .wobble || self == .reese {
            let lfo = patch.addVoiceModule(.lfo, values: self == .wobble ? [4.67, 0.94, 0] : [0.73, 0.75, 0])
            patch.wire(clock, 2, lfo, 1)
            patch.wire(lfo, self == .wobble ? 1 : 0, filter, 1)
            if self == .wobble { patch.wire(lfo, 0, other, 2) }
        } else {
            patch.wire(env, 0, filter, 1)
        }

        let amp = amplifier(in: &patch, source: filter, port: self == .wobble ? 1 : 0, envelope: env)
        let drive = patch.addVoiceModule(.drive, values: self == .beat ? [3.8, 0.46, 1] :
                                          self == .wobble ? [7.2, 0.82, 0] : [3.0, 0.64, 0])
        patch.wire(amp, 0, drive, 0)
        return drive
    }

    private func oscillator(in patch: inout Patch, sequence: RackModule, values: [Double]) -> RackModule {
        let osc = patch.addVoiceModule(.oscillator, values: values)
        patch.wire(sequence, 0, osc, 0)
        return osc
    }

    private func pluck(in patch: inout Patch, sequence: RackModule, values: [Double]) -> RackModule {
        let string = patch.addVoiceModule(.string, values: values)
        patch.wire(sequence, 0, string, 0)
        patch.wire(sequence, 1, string, 1)
        return string
    }

    private func envelope(in patch: inout Patch, sequence: RackModule, values: [Double]) -> RackModule {
        let env = patch.addVoiceModule(.envelope, values: values)
        patch.wire(sequence, 1, env, 0)
        return env
    }

    private func amplifier(in patch: inout Patch, source: RackModule, port: Int, envelope: RackModule) -> RackModule {
        let amp = patch.addVoiceModule(.vca, values: [0, 0.93, 0])
        patch.wire(source, port, amp, 0)
        patch.wire(envelope, 0, amp, 1)
        return amp
    }
}
