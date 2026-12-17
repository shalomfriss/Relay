import Foundation

enum ModuleKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case oscillator, noise, filter, vca, envelope, lfo, clock, sequencer, mixer
    case attenuverter, multiple, sampleHold, quantizer, slew, ring, delay, reverb
    case drive, output, scope, keyboard, divider, logic, comparator, follower, drums, string

    var id: Self { self }

    var dspKind: RelayKind {
        switch self {
        case .oscillator: RelayOsc
        case .noise: RelayNoise
        case .filter: RelayFilter
        case .vca: RelayVCA
        case .envelope: RelayADSR
        case .lfo: RelayLFO
        case .clock: RelayClock
        case .sequencer: RelaySequencer
        case .mixer: RelayMixer
        case .attenuverter: RelayAttenuverter
        case .multiple: RelayMultiple
        case .sampleHold: RelayHold
        case .quantizer: RelayQuantizer
        case .slew: RelaySlew
        case .ring: RelayRing
        case .delay: RelayDelay
        case .reverb: RelayReverb
        case .drive: RelayDrive
        case .output: RelayOutput
        case .scope: RelayScope
        case .keyboard: RelayKeyboard
        case .divider: RelayDivider
        case .logic: RelayLogic
        case .comparator: RelayComparator
        case .follower: RelayFollower
        case .drums: RelayDrums
        case .string: RelayString
        }
    }
}
