import Foundation

struct SoundPrompt {
    let original: String
    private let text: String
    private let words: Set<String>
    static let limit = 800

    init(_ input: String) {
        original = String(input.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.limit))
        text = original.lowercased()
        words = Set(text.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init))
    }

    func localPlan() -> SoundPlan {
        var plan = SoundPlan()
        let rhythm = genreRhythm()
        let hasGenre = rhythm != .none
        let wantDrums = hasGenre || has("beat", "drums", "rhythm", "groove")
        let beat = wantDrums || has("loop", "pattern", "sequence", "sequenced", "riff")
        let wantsPad = has("pad", "wash", "ambient", "choir", "lush")
        let wantsBass = has("bass", "sub", "808", "wobble", "reese") || rhythm == .dubstep
        let wantsPluck = has("pluck", "plucked", "mallet", "marimba", "guitar", "string", "strings", "keys")
        let soft = has("mellow", "smooth", "soft", "warm", "gentle")
        let heavy = has("dirty", "gritty", "heavy", "aggressive", "distorted", "fuzz", "growl")
        let hasHat = has("hihat") || text.contains("hi-hat") || text.contains("hi hat")
        let percussionOnly = (has("kick", "snare") || hasHat) &&
            !has("bass", "lead", "pad", "chord", "riff", "pluck", "synth", "melody") && !hasGenre

        plan.title = title(for: rhythm, pad: wantsPad, bass: wantsBass, pluck: wantsPluck)
        plan.rhythm = wantDrums ? (rhythm == .none ? .house : rhythm) : .none
        plan.tempo = rhythm.preset?.genre?.tempo ?? (wantsPad ? 86 : 112)
        plan.mode = beat || percussionOnly ? .sequence : .keyboard
        if has("drone", "continuous") { plan.mode = .drone }
        if wantsBass || rhythm == .dnb || rhythm == .trap {
            plan.octave = -2
            plan.wave = has("sub", "808") || rhythm == .trap ? .sine : .saw
            plan.cutoff = rhythm == .dubstep ? 910 : 720
            plan.attack = 0.007
            plan.sustain = 0.76
            plan.drive = heavy ? 0.70 : 0.25
        }
        if wantsPluck || rhythm == .metal || rhythm == .garage {
            plan.voice = .string
            plan.octave = rhythm == .metal ? -2 : -1
            plan.interval = rhythm == .metal ? 7 : 0
            plan.blend = rhythm == .metal ? 0.57 : 0.20
            plan.cutoff = rhythm == .metal ? 3280 : 2200
            plan.attack = 0.002
            plan.decay = rhythm == .metal ? 0.15 : 0.48
            plan.sustain = 0.15
            plan.release = 0.26
            if rhythm == .metal { plan.drive = 0.83 }
        }
        if wantsPad {
            plan.wave = .triangle
            plan.interval = 7
            plan.detune = 11
            plan.cutoff = 2050
            plan.attack = 0.52
            plan.decay = 0.80
            plan.sustain = 0.69
            plan.release = 1.35
            plan.space = .reverb
            plan.wet = 0.39
        }
        if soft { plan.cutoff *= 0.72 }
        if heavy { plan.drive = max(plan.drive, 0.65) }
        if has("wobble", "wobbly") || rhythm == .dubstep {
            plan.modulation = .filter
            plan.filter = .bandpass
            plan.rate = 4.5
            plan.depth = 0.80
        } else if has("evolving", "moving") || wantsPad {
            plan.modulation = .filter
            plan.rate = 0.26
        }
        if has("noise") && !has("bass", "pad", "lead") { plan.voice = .noise }
        if percussionOnly {
            plan.voice = .drums
            plan.rhythm = has("kick") ? .kick : has("snare") ? .snare : .hat
        }
        applyExplicit(to: &plan)
        return plan
    }

    func applyExplicit(to plan: inout SoundPlan) {
        if let bpm = number(#"\b([0-9]{2,3}(?:\.[0-9]+)?)\s*(?:bpm|beats per minute)\b"#) {
            plan.tempo = min(max(bpm, 30), 300)
        }
        let frequency = match(#"\b(?:cutoff|filter|low[ -]?pass|band[ -]?pass|high[ -]?pass|notch)\s*(?:at|of|=|to)?\s*([0-9]+(?:\.[0-9]+)?)\s*(khz|hz)\b"#)
        if let frequency, let value = Double(frequency[1]) {
            plan.cutoff = value * (frequency[2] == "khz" ? 1000 : 1)
        }
        let rate = number(#"\b(?:lfo|wobble|vibrato|tremolo)\s*(?:rate\s*)?(?:at\s*|=\s*)?([0-9]+(?:\.[0-9]+)?)\s*hz\b"#) ??
            number(#"\b([0-9]+(?:\.[0-9]+)?)\s*hz\s+(?:lfo|wobble|vibrato|tremolo)\b"#)
        if let rate {
            plan.rate = rate
            if plan.modulation == .none { plan.modulation = .filter }
        }
        if let attack = time("attack") { plan.attack = attack }
        if let decay = time("decay") { plan.decay = decay }
        if let release = time("release") { plan.release = release }
        if let octave = number(#"\boctave\s*(-?[0-9])\b"#) { plan.octave = Int(octave) }
        if let root = match(#"\b(?:key of\s+|in\s+)?([a-g])([#b♯♭]?)\s+(minor|major)\b"#) {
            let offsets = ["c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11]
            let shift = root[2] == "#" || root[2] == "♯" ? 1 : root[2].isEmpty ? 0 : -1
            plan.transpose = (offsets[root[1]] ?? 0) + shift
            plan.notes = root[3] == "major" ? [0, 4, 7, 11, 9, 7, 5, 2] : [0, 3, 7, 10, 8, 7, 5, 2]
        }

        if has("sine") { plan.wave = .sine }
        if has("triangle") { plan.wave = .triangle }
        if has("saw", "sawtooth") { plan.wave = .saw }
        if has("square", "pulse") { plan.wave = .pulse }
        if has("detuned", "wide") { plan.detune = max(plan.detune, 11); plan.blend = max(plan.blend, 0.34) }
        if text.contains("single oscillator") || text.contains("one oscillator") { plan.blend = 0 }
        if has("lowpass") || text.contains("low pass") || text.contains("low-pass") { plan.filter = .lowpass }
        if has("bandpass") || text.contains("band pass") || text.contains("band-pass") { plan.filter = .bandpass }
        if has("highpass") || text.contains("high pass") || text.contains("high-pass") { plan.filter = .highpass }
        if has("notch") { plan.filter = .notch }
        if has("dark", "muted") && frequency == nil { plan.cutoff = min(plan.cutoff, 920) }
        if has("bright", "airy") && frequency == nil { plan.cutoff = max(plan.cutoff, 2500) }
        if has("resonant", "acid") { plan.resonance = max(plan.resonance, 0.67) }
        if has("vibrato") { plan.modulation = .pitch }
        if has("tremolo") { plan.modulation = .tremolo }
        if has("pwm") || text.contains("pulse width modulation") {
            plan.modulation = .pulseWidth
            plan.wave = .pulse
        }
        let noReverb = text.contains("no reverb") || text.contains("without reverb")
        let noDelay = text.contains("no delay") || text.contains("without delay")
        if has("reverb", "wash") && !noReverb { plan.space = .reverb }
        if has("delay", "echo", "echoes") && !noDelay { plan.space = .delay }
        if has("shimmer", "spacious") && !noReverb { plan.space = .reverb; plan.wet = max(plan.wet, 0.38) }
        if has("dry") || text.contains("no effects") || noReverb && plan.space == .reverb ||
            noDelay && plan.space == .delay { plan.space = .dry }
        if text.contains("no distortion") || has("clean") { plan.drive = 0 }
        if text.contains("no drums") || text.contains("without drums") || text.contains("no percussion") { plan.rhythm = .none }
        if has("keyboard", "midi") || text.contains("play by hand") { plan.mode = .keyboard }
    }

    private func genreRhythm() -> SoundPlan.Rhythm {
        if has("dubstep") { return .dubstep }
        if has("dnb", "jungle", "reese") || text.contains("drum and bass") || text.contains("drum & bass") { return .dnb }
        if has("trap", "808") && has("beat", "trap", "drums") { return .trap }
        if has("metal", "guitar") && (has("metal") || text.contains("palm mute")) { return .metal }
        if has("bap") || text.contains("hip hop") || text.contains("hip-hop") { return .hiphop }
        if text.contains("big beat") || has("breakbeat") { return .bigbeat }
        if has("garage") || text.contains("two step") { return .garage }
        if has("house", "techno", "trance") { return .house }
        return .none
    }

    private func title(for rhythm: SoundPlan.Rhythm, pad: Bool, bass: Bool, pluck: Bool) -> String {
        let tint = ["dark", "warm", "airy", "heavy", "soft", "bright", "gritty"].first { words.contains($0) }
        let prefix = tint.map { $0.capitalized + " " } ?? ""
        if pad { return prefix + "Pad" }
        if bass { return prefix + "Bass" }
        if pluck { return prefix + "Pluck" }
        if let genre = rhythm.preset?.detail { return prefix + genre }
        return prefix + (has("drone") ? "Drone" : has("kick") ? "Kick" : has("snare") ? "Snare" : "Synth Voice")
    }

    private func has(_ options: String...) -> Bool { options.contains { words.contains($0) } }

    private func match(_ pattern: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (0..<match.numberOfRanges).map {
            guard let range = Range(match.range(at: $0), in: text) else { return "" }
            return String(text[range])
        }
    }

    private func number(_ pattern: String) -> Double? { match(pattern).flatMap { Double($0[1]) } }

    private func time(_ label: String) -> Double? {
        let after = "\\b" + label + #"\s*(?:of|at|=|to)?\s*([0-9]+(?:\.[0-9]+)?)\s*(ms|s|seconds?)\b"#
        let before = #"\b([0-9]+(?:\.[0-9]+)?)\s*(ms|s|seconds?)\s+"# + label + #"\b"#
        guard let result = match(after) ?? match(before), let value = Double(result[1]) else { return nil }
        return result[2] == "ms" ? value / 1000 : value
    }
}
