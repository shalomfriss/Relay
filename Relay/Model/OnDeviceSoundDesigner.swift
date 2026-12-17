import FoundationModels

@available(macOS 26, *)
enum OnDeviceSoundDesigner {
    static var available: Bool {
        if case .available = SystemLanguageModel.default.availability { return true }
        return false
    }

    static func plan(for prompt: SoundPrompt) async throws -> SoundPlan {
        let session = LanguageModelSession(instructions: """
            Translate the musician's request into settings for a modular synthesizer.
            Name the resulting sound in two to four words. Make it playable and choose settings
            that sound clearly different for different requests. Use analog for oscillator patches,
            string for plucked or guitar timbres, noise for noise textures, and drums for isolated
            percussion or drum-only grooves. Keyboard mode is for sounds the musician plays.
            Sequence mode is for riffs, loops, rhythmic genres, and drum patterns. Drone mode is for
            sustained texture. A rhythm is optional. Choose none unless percussion was asked for or
            the request describes a genre beat. Use kick, snare or hat for isolated percussion.
            Use bandpass plus filter modulation for dubstep wobble, low sine for a sub, and slow
            attack plus reverb for pads. For a string riff use short decay for palm mutes.
            Filter frequency is in Hz. Envelope segments are in seconds. Levels and mix amounts
            are 0 to 1. Choose actual musical values and follow any numbers the musician specifies.
            Notes are relative semitone offsets for eight sequencer steps. Keep the schema fields
            focused on synthesis, even when the request references an artist or song.
            """)
        let response = try await session.respond(to: prompt.original, generating: ModelSoundPlan.self)
        var plan = response.content.soundPlan
        prompt.applyExplicit(to: &plan)
        return plan
    }
}

@available(macOS 26, *)
@Generable
private struct ModelSoundPlan {
    @Guide(description: "Short original name for the resulting patch")
    var title: String
    var voice: ModelVoice
    var time: ModelTiming
    var tone: ModelTone

    var soundPlan: SoundPlan {
        var plan = SoundPlan()
        plan.title = title
        plan.voice = SoundPlan.Voice(rawValue: String(describing: voice.source)) ?? .analog
        plan.mode = SoundPlan.Mode(rawValue: String(describing: time.mode)) ?? .keyboard
        plan.wave = SoundPlan.Wave(rawValue: String(describing: voice.wave)) ?? .saw
        plan.octave = voice.octave
        plan.interval = voice.interval
        plan.detune = voice.detune
        plan.blend = voice.blend
        plan.notes = time.notes
        plan.transpose = time.transpose
        plan.tempo = time.bpm
        plan.filter = SoundPlan.Filter(rawValue: String(describing: tone.filter)) ?? .lowpass
        plan.cutoff = tone.cutoff
        plan.resonance = tone.resonance
        plan.attack = time.attack
        plan.decay = time.decay
        plan.sustain = time.sustain
        plan.release = time.release
        plan.modulation = SoundPlan.Motion(rawValue: String(describing: tone.modulation)) ?? .none
        plan.rate = tone.rate
        plan.depth = tone.depth
        plan.drive = tone.drive
        plan.space = SoundPlan.Space(rawValue: String(describing: tone.space)) ?? .dry
        plan.wet = tone.wet
        plan.rhythm = SoundPlan.Rhythm(rawValue: String(describing: time.rhythm)) ?? .none
        return plan
    }
}

@available(macOS 26, *)
@Generable
private struct ModelVoice {
    @Generable enum Source { case analog, string, noise, drums }
    @Generable enum Wave { case sine, triangle, saw, pulse }
    var source: Source
    var wave: Wave
    @Guide(description: "Oscillator octave relative to middle C", .range(-3...3))
    var octave: Int
    @Guide(description: "Second voice interval in semitones", .range(-12...12))
    var interval: Int
    @Guide(description: "Second oscillator fine tuning in cents", .range(-50.0...50.0))
    var detune: Double
    @Guide(description: "Second voice level, zero for a single voice", .range(0.0...0.85))
    var blend: Double
}

@available(macOS 26, *)
@Generable
private struct ModelTiming {
    @Generable enum Mode { case keyboard, sequence, drone }
    @Generable enum Rhythm { case none, kick, snare, hat, dubstep, dnb, hiphop, house, bigbeat, metal, trap, garage }
    var mode: Mode
    var rhythm: Rhythm
    @Guide(.range(30.0...300.0)) var bpm: Double
    @Guide(description: "Key transposition in semitones", .range(-12...12))
    var transpose: Int
    @Guide(description: "Eight relative pitches in semitones", .count(8))
    var notes: [Int]
    @Guide(description: "Attack in seconds", .range(0.001...4.0)) var attack: Double
    @Guide(description: "Decay in seconds", .range(0.005...4.0)) var decay: Double
    @Guide(description: "Sustain level", .range(0.0...1.0)) var sustain: Double
    @Guide(description: "Release in seconds", .range(0.005...6.0)) var release: Double
}

@available(macOS 26, *)
@Generable
private struct ModelTone {
    @Generable enum Filter { case lowpass, bandpass, highpass, notch }
    @Generable enum Motion { case none, filter, pitch, pulseWidth, tremolo }
    @Generable enum Space { case dry, delay, reverb }
    var filter: Filter
    @Guide(description: "Filter cutoff in Hz", .range(30.0...18_000.0)) var cutoff: Double
    @Guide(.range(0.0...1.0)) var resonance: Double
    var modulation: Motion
    @Guide(description: "LFO rate in Hz", .range(0.03...32.0)) var rate: Double
    @Guide(description: "LFO depth", .range(0.0...1.0)) var depth: Double
    @Guide(description: "Saturation amount", .range(0.0...1.0)) var drive: Double
    var space: Space
    @Guide(description: "Effect mix", .range(0.0...0.82)) var wet: Double
}
