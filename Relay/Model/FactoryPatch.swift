import Foundation

enum FactoryPatch: String, CaseIterable, Identifiable {
    case copper = "Copper Current"
    case bloom = "Night Bloom"
    case random = "Drifting Circuit"
    case lead = "Direct Lead"
    case empty = "Empty Rack"
    case dubstep = "Sub Pressure"
    case drumAndBass = "Reese Runner"
    case liquid = "Glass Breaks"
    case bigBeat = "Heavy Breaks"
    case hipHop = "Dusty Loop"
    case trap = "808 After Hours"
    case house = "Warm Floor"
    case techno = "Acid Relay"
    case trance = "Prism Lift"
    case garage = "Two-Step Signal"
    case electro = "Machine Funk"
    case metal = "Palm Mute"

    var id: Self { self }
    static let starters: [Self] = [.copper, .bloom, .random, .lead, .empty]
    static var genrePatches: [Self] { allCases.filter { !starters.contains($0) } }
    var detail: String {
        switch self {
        case .copper: "Dual VCO sequence"
        case .bloom: "Spaced stereo pulse"
        case .random: "Clocked random voltages"
        case .lead: "Keyboard / MIDI voice"
        case .empty: "Start with stereo output"
        default: genre?.name ?? rawValue
        }
    }

    var icon: String {
        switch self {
        case .copper: "waveform.path"
        case .bloom: "sparkle"
        case .random: "point.3.connected.trianglepath.dotted"
        case .lead: "pianokeys"
        case .empty: "square.dashed"
        case .metal: "guitars"
        case .house, .garage, .trance: "music.note"
        case .hipHop, .bigBeat, .trap: "hifispeaker"
        default: "waveform"
        }
    }

    func make() -> Patch {
        switch self {
        case .copper, .bloom: makeSequence()
        case .random: makeRandom()
        case .lead: makeLead()
        case .empty: Patch(name: rawValue, modules: [RackModule(.output)])
        default: genre?.make(title: rawValue) ?? Patch(name: rawValue, modules: [RackModule(.output)])
        }
    }

    private func makeSequence() -> Patch {
        let night = self == .bloom
        let clock = RackModule(.clock, values: [night ? 0.64 : 0.49])
        let notes = night ? [0, 7, 12, 15, 10, 7, 3, 5] : [0, 7, 12, 3, 0, 10, 7, 3]
        let sequence = RackModule(.sequencer, sequence: notes.enumerated().map {
            SequenceStep(note: $0.element, gate: night ? $0.offset != 5 : $0.offset != 6)
        })
        let osc1 = RackModule(.oscillator, values: [-2, 0, 0.50, 0.3])
        let osc2 = RackModule(.oscillator, values: [-1, night ? 0.11 : -0.08, 0.37, 0.3])
        let mix = RackModule(.mixer, values: [0.78, night ? 0.6 : 0.34, 0.38, 0.38])
        let filter = RackModule(.filter, values: [night ? 540 : 860, 0.46, 0.53, 0.22])
        let lfo = RackModule(.lfo, values: [night ? 0.17 : 0.34, 0.58, 1])
        let env = RackModule(.envelope, values: night ? [0.035, 0.26, 0.42, 0.67] : [0.007, 0.12, 0.38, 0.20])
        let amp = RackModule(.vca, values: [0, 0.93, 0])
        let effect = night ? RackModule(.reverb, values: [0.83, 0.46, 0.48]) :
            RackModule(.delay, values: [0.278, 0.59, 0.29, 1])
        let scope = RackModule(.scope, values: [0.051, 2.2])
        let output = RackModule(.output)
        var patch = Patch(name: rawValue, tempo: night ? 78 : 108,
                          modules: [clock, sequence, osc1, osc2, mix, filter, lfo, env, amp, effect, scope, output])
        patch.wire(clock, 1, sequence, 0)
        patch.wire(clock, 2, sequence, 1)
        patch.wire(sequence, 0, osc1, 0)
        patch.wire(sequence, 0, osc2, 0)
        patch.wire(sequence, 1, env, 0)
        patch.wire(osc1, night ? 0 : 2, mix, 0)
        patch.wire(osc2, night ? 1 : 3, mix, 1)
        patch.wire(mix, 0, filter, 0)
        patch.wire(lfo, 1, filter, 1)
        patch.wire(filter, 0, amp, 0)
        patch.wire(env, 0, amp, 1)
        patch.wire(amp, 0, effect, 0)
        patch.wire(effect, 0, scope, 0)
        patch.wire(scope, 0, output, 0)
        patch.wire(effect, 1, output, 1)
        return patch
    }

    private func makeRandom() -> Patch {
        let clock = RackModule(.clock)
        let divider = RackModule(.divider)
        let hold = RackModule(.sampleHold)
        let quantizer = RackModule(.quantizer, values: [3])
        let slew = RackModule(.slew, values: [0.024, 0.028])
        let osc = RackModule(.oscillator, values: [-1])
        let filter = RackModule(.filter, values: [690, 0.62, 0.60])
        let env = RackModule(.envelope, values: [0.011, 0.13, 0.48, 0.28])
        let vca = RackModule(.vca)
        let delay = RackModule(.delay, values: [0.312, 0.64, 0.38, 1])
        let scope = RackModule(.scope)
        let out = RackModule(.output)
        var patch = Patch(name: rawValue, tempo: 92,
                          modules: [clock, divider, hold, quantizer, slew, osc, filter, env, vca, delay, scope, out])
        patch.wire(clock, 1, divider, 0)
        patch.wire(clock, 2, divider, 1)
        patch.wire(divider, 1, hold, 1)
        patch.wire(divider, 1, env, 0)
        patch.wire(hold, 0, quantizer, 0)
        patch.wire(quantizer, 0, slew, 0)
        patch.wire(slew, 0, osc, 0)
        patch.wire(osc, 2, filter, 0)
        patch.wire(env, 0, filter, 1)
        patch.wire(env, 0, vca, 1)
        patch.wire(filter, 0, vca, 0)
        patch.wire(vca, 0, delay, 0)
        patch.wire(delay, 0, scope, 0)
        patch.wire(scope, 0, out, 0)
        patch.wire(delay, 1, out, 1)
        return patch
    }

    private func makeLead() -> Patch {
        let keys = RackModule(.keyboard)
        let osc = RackModule(.oscillator, values: [-1, 0, 0.42, 0.35])
        let filter = RackModule(.filter, values: [1160, 0.43, 0.45, 0.2])
        let env = RackModule(.envelope, values: [0.014, 0.16, 0.70, 0.24])
        let amp = RackModule(.vca)
        let drive = RackModule(.drive, values: [1.6, 0.32, 0])
        let reverb = RackModule(.reverb)
        let scope = RackModule(.scope)
        let output = RackModule(.output)
        var patch = Patch(name: rawValue, modules: [keys, osc, filter, env, amp, drive, reverb, scope, output])
        patch.wire(keys, 0, osc, 0)
        patch.wire(keys, 1, env, 0)
        patch.wire(keys, 2, filter, 1)
        patch.wire(osc, 3, filter, 0)
        patch.wire(filter, 0, amp, 0)
        patch.wire(env, 0, amp, 1)
        patch.wire(amp, 0, drive, 0)
        patch.wire(drive, 0, reverb, 0)
        patch.wire(reverb, 0, scope, 0)
        patch.wire(scope, 0, output, 0)
        patch.wire(reverb, 1, output, 1)
        return patch
    }
}

extension Patch {
    mutating func wire(_ from: RackModule, _ output: Int, _ to: RackModule, _ input: Int) {
        let kind = from.kind.spec.outputs[output].signal
        cables.append(PatchCable(source: Jack(module: from.id, index: output, isOutput: true),
                                 target: Jack(module: to.id, index: input, isOutput: false),
                                 color: .standard(for: kind)))
    }
}
