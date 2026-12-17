import Foundation

enum SoundPatchBuilder {
    static func make(_ plan: SoundPlan) -> Patch {
        let title = String(plan.title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(48))
        let tempo = bounded(plan.tempo, 30...300, fallback: 112)
        var patch = Patch(name: title.isEmpty ? "Custom Sound" : title, tempo: tempo, modules: [])
        let rhythm = plan.voice == .drums && plan.rhythm == .none ? SoundPlan.Rhythm.kick : plan.rhythm
        let clocked = plan.mode == .sequence || rhythm != .none || plan.voice == .string && plan.mode == .drone
        let clock = clocked ? patch.addVoiceModule(.clock, values: [0.54]) : nil
        var drums: RackModule?
        if let pattern = rhythm.hitPattern, let clock {
            let kit = rhythm.preset?.genre?.kit ?? [48, 0.21, 0.63, 0.055]
            let module = RackModule(.drums, values: kit, drums: pattern)
            patch.modules.append(module)
            patch.wire(clock, 1, module, 0)
            patch.wire(clock, 2, module, 1)
            drums = module
        }

        let voice = plan.voice == .drums ? nil : synthesize(plan, clock: clock, in: &patch)
        let signal: RackModule?
        let port: Int
        switch (voice, drums) {
        case let (.some(voice), .some(drums)):
            let mix = patch.addVoiceModule(.mixer, values: [0.81, 0.77, 0.42, 0.80])
            for index in 0..<3 { patch.wire(drums, index, mix, index) }
            patch.wire(voice, 0, mix, 3)
            signal = mix
            port = 0
        case let (.some(voice), .none):
            signal = voice
            port = 0
        case let (.none, .some(drums)):
            signal = drums
            port = 3
        default:
            signal = nil
            port = 0
        }

        let wet = bounded(plan.wet, 0.06...0.82, fallback: 0.25)
        let fx: RackModule?
        switch plan.space {
        case .dry: fx = nil
        case .delay: fx = patch.addVoiceModule(.delay, values: [60 / tempo * 0.75, 0.42, wet, 1])
        case .reverb: fx = patch.addVoiceModule(.reverb, values: [0.68, 0.51, wet])
        }
        if let signal, let fx { patch.wire(signal, port, fx, 0) }

        let scope = patch.addVoiceModule(.scope, values: [0.045, 1.8])
        let output = patch.addVoiceModule(.output, values: [0.76, 0])
        if let fx {
            patch.wire(fx, 0, scope, 0)
            patch.wire(fx, 1, output, 1)
        } else if let signal {
            patch.wire(signal, port, scope, 0)
        }
        patch.wire(scope, 0, output, 0)
        return patch
    }

    private static func synthesize(_ plan: SoundPlan, clock: RackModule?, in patch: inout Patch) -> RackModule {
        let pitch: RackModule?
        switch plan.mode {
        case .keyboard:
            pitch = patch.addVoiceModule(.keyboard, values: [Double(min(max(plan.transpose, -24), 24))])
        case .sequence:
            let transpose = min(max(plan.transpose, -24), 24)
            let steps = plan.notes.prefix(8).map { SequenceStep(note: min(max($0, -24), 36)) }
            let sequence = RackModule(.sequencer, values: [8, Double(transpose)], sequence: steps)
            patch.modules.append(sequence)
            if let clock {
                patch.wire(clock, 3, sequence, 0)
                patch.wire(clock, 2, sequence, 1)
            }
            pitch = sequence
        case .drone:
            pitch = nil
        }

        let lfo = plan.modulation == .none ? nil :
            patch.addVoiceModule(.lfo, values: [plan.rate, bounded(plan.depth, 0...1, fallback: 0.36), 0])
        let blend = bounded(plan.blend, 0...0.85, fallback: 0.30)
        let generator = makeVoice(plan, secondary: false, pitch: pitch, clock: clock, lfo: lfo, in: &patch)
        let source: RackModule
        let output: Int
        if blend > 0.015, plan.voice != .noise {
            let second = makeVoice(plan, secondary: true, pitch: pitch, clock: clock, lfo: lfo, in: &patch)
            let mix = patch.addVoiceModule(.mixer, values: [0.94, blend, 0, 0])
            patch.wire(generator, oscPort(plan), mix, 0)
            patch.wire(second, oscPort(plan), mix, 1)
            source = mix
            output = 0
        } else {
            source = generator
            output = oscPort(plan)
        }

        let filter = patch.addVoiceModule(.filter, values: [plan.cutoff, plan.resonance, 0.76, 0.10])
        patch.wire(source, output, filter, 0)
        if plan.modulation == .filter, let lfo { patch.wire(lfo, 1, filter, 1) }
        let amp = patch.addVoiceModule(.vca, values: pitch == nil ? [0.68, 0.92] : [0, 0.92])
        patch.wire(filter, plan.filter.port, amp, 0)
        if let pitch {
            let env = patch.addVoiceModule(.envelope, values: [plan.attack, plan.decay, plan.sustain, plan.release])
            patch.wire(pitch, 1, env, 0)
            patch.wire(env, 0, amp, 1)
        }

        var last = amp
        if plan.modulation == .tremolo, let lfo {
            let tremolo = patch.addVoiceModule(.vca, values: [0.64, 0.59, 0])
            patch.wire(last, 0, tremolo, 0)
            patch.wire(lfo, 0, tremolo, 1)
            last = tremolo
        }
        let drive = bounded(plan.drive, 0...1, fallback: 0)
        if drive > 0.025 {
            let shaper = patch.addVoiceModule(.drive, values: [1 + drive * 8, drive, 0])
            patch.wire(last, 0, shaper, 0)
            last = shaper
        }
        return last
    }

    private static func makeVoice(_ plan: SoundPlan, secondary: Bool, pitch: RackModule?,
                                  clock: RackModule?, lfo: RackModule?, in patch: inout Patch) -> RackModule {
        let octave = min(max(plan.octave, -3), 3)
        let interval = secondary ? min(max(plan.interval, -12), 12) : 0
        let module: RackModule
        switch plan.voice {
        case .string:
            let decay = bounded(plan.decay + plan.release, 0.065...2.6, fallback: 0.65)
            module = patch.addVoiceModule(.string, values: [Double(octave), Double(interval), decay, 0.68])
            if let pitch {
                patch.wire(pitch, 0, module, 0)
                patch.wire(pitch, 1, module, 1)
            } else if let clock {
                patch.wire(clock, 0, module, 1)
            }
        case .noise, .drums:
            module = patch.addVoiceModule(.noise, values: [0.59])
        case .analog:
            let cents = secondary ? bounded(plan.detune, -55...55, fallback: 8) : 0
            let pitchMod = plan.modulation == .pitch ? bounded(plan.depth * 0.26, 0...0.26, fallback: 0.08) : 0
            let dronePitch = pitch == nil ? min(max(plan.transpose, -12), 12) : 0
            let tune = Double(interval + dronePitch) + cents / 100
            let adjustedOctave = tune > 12 && octave < 3 ? octave + 1 : tune < -12 && octave > -3 ? octave - 1 : octave
            module = patch.addVoiceModule(.oscillator, values: [Double(adjustedOctave),
                tune - Double(adjustedOctave - octave) * 12, 0.48, pitchMod])
            if let pitch { patch.wire(pitch, 0, module, 0) }
            if let lfo, plan.modulation == .pitch { patch.wire(lfo, 0, module, 1) }
            if let lfo, plan.modulation == .pulseWidth { patch.wire(lfo, 1, module, 2) }
        }
        return module
    }

    private static func oscPort(_ plan: SoundPlan) -> Int { plan.voice == .analog ? plan.wave.port : 0 }

    private static func bounded(_ number: Double, _ range: ClosedRange<Double>, fallback: Double) -> Double {
        number.isFinite ? min(max(number, range.lowerBound), range.upperBound) : fallback
    }
}
