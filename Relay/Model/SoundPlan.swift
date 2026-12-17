import Foundation

struct SoundPlan {
    enum Voice: String { case analog, string, noise, drums }
    enum Mode: String { case keyboard, sequence, drone }
    enum Wave: String {
        case sine, triangle, saw, pulse
        var port: Int {
            switch self {
            case .sine: 0
            case .triangle: 1
            case .saw: 2
            case .pulse: 3
            }
        }
    }
    enum Filter: String {
        case lowpass, bandpass, highpass, notch
        var port: Int {
            switch self {
            case .lowpass: 0
            case .bandpass: 1
            case .highpass: 2
            case .notch: 3
            }
        }
    }
    enum Motion: String { case none, filter, pitch, pulseWidth, tremolo }
    enum Space: String { case dry, delay, reverb }
    enum Rhythm: String {
        case none, kick, snare, hat, dubstep, dnb, hiphop, house, bigbeat, metal, trap, garage

        var preset: FactoryPatch? {
            switch self {
            case .dubstep: .dubstep
            case .dnb: .drumAndBass
            case .hiphop: .hipHop
            case .house: .house
            case .bigbeat: .bigBeat
            case .metal: .metal
            case .trap: .trap
            case .garage: .garage
            default: nil
            }
        }

        var hitPattern: DrumPattern? {
            switch self {
            case .none: nil
            case .kick: DrumPattern(kick: [0, 4, 8, 12], snare: [], hat: [], accents: ([0, 8], [], []))
            case .snare: DrumPattern(kick: [], snare: [4, 12], hat: [], accents: ([], [4, 12], []))
            case .hat: DrumPattern(kick: [], snare: [], hat: [2, 6, 10, 14], accents: ([], [], [6, 14]))
            default: preset?.genre?.rhythm ?? .standard
            }
        }
    }

    var title = "Custom Sound"
    var voice = Voice.analog
    var mode = Mode.keyboard
    var wave = Wave.saw
    var octave = -1
    var interval = 0
    var detune = 8.0
    var blend = 0.30
    var notes = [0, 0, 7, 3, 0, 10, 7, 3]
    var transpose = 0
    var tempo = 112.0
    var filter = Filter.lowpass
    var cutoff = 1600.0
    var resonance = 0.40
    var attack = 0.017
    var decay = 0.19
    var sustain = 0.60
    var release = 0.31
    var modulation = Motion.none
    var rate = 2.0
    var depth = 0.36
    var drive = 0.10
    var space = Space.dry
    var wet = 0.24
    var rhythm = Rhythm.none
}
