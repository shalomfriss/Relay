import AudioKit
import AVFoundation
import XCTest
@testable import Relay

@MainActor
final class RackRenderTests: XCTestCase {
    func testPromptBuiltPatchRendersAudibleSignal() throws {
        let request = SoundPrompt("Dirty dubstep wobble bass at 140 BPM in F minor, bandpass at 960 Hz, no drums")
        let patch = try SoundPatchBuilder.make(request.localPlan()).validated()
        let fixture = try OfflineRack(patch)
        XCTAssertLessThan(try fixture.render(seconds: 0.06).rms, 0.0001)
        fixture.audio.transport(running: true, bpm: patch.tempo)
        XCTAssertGreaterThan(try fixture.render(seconds: 1.3).rms, 0.065)
    }

    func testEachGenrePresetHasAudibleDrumsAndVoice() throws {
        for preset in FactoryPatch.genrePatches {
            var patch = try preset.make().validated()
            let drums = try XCTUnwrap(patch.modules.first { $0.kind == .drums })
            let fixture = try OfflineRack(patch)
            XCTAssertLessThan(try fixture.render(seconds: 0.05).rms, 0.0001, preset.rawValue)
            fixture.audio.transport(running: true, bpm: patch.tempo)
            let fullBar = 60 / patch.tempo * 4
            let full = try fixture.render(seconds: fullBar - 0.003)
            XCTAssertGreaterThan(full.rms, 0.065, preset.rawValue)
            XCTAssertLessThan(full.peak, 0.95, preset.rawValue)
            XCTAssertTrue(full.left.allSatisfy(\.isFinite), preset.rawValue)
            XCTAssertTrue(full.right.allSatisfy(\.isFinite), preset.rawValue)
            XCTAssertEqual(fixture.audio.playhead(drums.id), 15, preset.rawValue)

            patch.cables.removeAll { $0.source.module == drums.id }
            fixture.audio.apply(patch)
            _ = try fixture.render(seconds: 0.35)
            let solo = try fixture.render(seconds: fullBar)
            XCTAssertGreaterThan(solo.rms, 0.023, preset.rawValue)
            XCTAssertGreaterThan(full.rms, solo.rms + 0.003, preset.rawValue)
        }
    }

    func testDrumStepEditsReachAudioEngineOnNextLoop() throws {
        let clock = RackModule(.clock)
        let drums = RackModule(.drums, drums: DrumPattern(kick: [], snare: [], hat: []))
        let output = RackModule(.output)
        var patch = Patch(name: "Drum Probe", tempo: 120, modules: [clock, drums, output])
        patch.connect(clock, 1, drums, 0)
        patch.connect(clock, 2, drums, 1)
        patch.connect(drums, 0, output, 0)
        let fixture = try OfflineRack(patch)
        fixture.audio.transport(running: true, bpm: patch.tempo)
        XCTAssertLessThan(try fixture.render(seconds: 0.12).rms, 0.0001)
        patch.modules[1].drums?.set(2, lane: .kick, step: 1)
        fixture.audio.apply(patch)
        XCTAssertGreaterThan(try fixture.render(seconds: 0.125).rms, 0.12)
    }

    func testFactoryPatchesRenderThroughAudioKit() throws {
        for preset in [FactoryPatch.copper, .bloom, .random] {
            let patch = try preset.make().validated()
            let fixture = try OfflineRack(patch)
            let stopped = try fixture.render(seconds: 0.15)
            XCTAssertLessThan(stopped.rms, 0.0001, preset.rawValue)

            fixture.audio.transport(running: true, bpm: patch.tempo)
            let playing = try fixture.render(seconds: 1.8)
            XCTAssertGreaterThan(playing.rms, 0.012, preset.rawValue)
            XCTAssertLessThan(playing.peak, 0.96, preset.rawValue)
            XCTAssertTrue(playing.left.allSatisfy(\.isFinite))
            XCTAssertTrue(playing.right.allSatisfy(\.isFinite))

            let scope = try XCTUnwrap(patch.modules.first { $0.kind == .scope })
            XCTAssertGreaterThan(fixture.audio.scope(scope.id).map(abs).max() ?? 0, 0.008)

            if preset == .copper || preset == .bloom {
                let sequence = try XCTUnwrap(patch.modules.first { $0.kind == .sequencer })
                XCTAssertGreaterThan(fixture.audio.playhead(sequence.id), 0)
                XCTAssertGreaterThan(playing.sideDifference, 0.002)
            }
            fixture.audio.transport(running: false, bpm: patch.tempo)
            _ = try fixture.render(seconds: 3.8)
            XCTAssertLessThan(try fixture.render(seconds: 0.25).rms, 0.0015, preset.rawValue)
        }
    }

    func testKeyboardGateAndOscillatorPitch() throws {
        let midi = RackModule(.keyboard)
        let oscillator = RackModule(.oscillator, values: [0])
        let envelope = RackModule(.envelope, values: [0.007, 0.045, 0.8, 0.065])
        let amplifier = RackModule(.vca)
        let output = RackModule(.output, values: [0.6, -1])
        var patch = Patch(name: "Keyboard Probe", modules: [output, amplifier, oscillator, midi, envelope])
        patch.connect(midi, 0, oscillator, 0)
        patch.connect(midi, 1, envelope, 0)
        patch.connect(envelope, 0, amplifier, 1)
        patch.connect(oscillator, 0, amplifier, 0)
        patch.connect(amplifier, 0, output, 0)
        let fixture = try OfflineRack(patch)

        fixture.audio.note(60, velocity: 100)
        _ = try fixture.render(seconds: 0.12)
        let c4 = try fixture.render(seconds: 0.25)
        XCTAssertEqual(c4.frequency, 261.63, accuracy: 4.1)
        XCTAssertGreaterThan(c4.rms, 0.09)
        XCTAssertLessThan(c4.right.map(abs).max() ?? 1, 0.001)

        fixture.audio.note(72, velocity: 110)
        let c5 = try fixture.render(seconds: 0.25)
        XCTAssertEqual(c5.frequency, 523.25, accuracy: 4.1)
        fixture.audio.note(72, velocity: 0)
        _ = try fixture.render(seconds: 0.15)
        XCTAssertLessThan(try fixture.render(seconds: 0.10).rms, 0.0005)
    }

    func testNoiseMixMultipleSlewRingAndDrive() throws {
        let noise = RackModule(.noise, values: [0.8])
        let osc = RackModule(.oscillator, values: [0])
        let mult = RackModule(.multiple)
        let slew = RackModule(.slew, values: [0.002, 0.002])
        let drive = RackModule(.drive, values: [5, 0.75, 1])
        let ring = RackModule(.ring)
        let mix = RackModule(.mixer, values: [0.5, 0.5, 0, 0])
        let out = RackModule(.output)
        var patch = Patch(name: "Processing Probe", modules: [noise, osc, drive, out, mix, mult, ring, slew])
        patch.connect(noise, 1, mult, 0)
        patch.connect(mult, 1, slew, 0)
        patch.connect(slew, 0, ring, 0)
        patch.connect(osc, 0, ring, 1)
        patch.connect(ring, 0, drive, 0)
        patch.connect(drive, 0, mix, 0)
        patch.connect(mult, 2, mix, 1)
        patch.connect(mix, 0, out, 0)
        let fixture = try OfflineRack(patch)

        let full = try fixture.render(seconds: 0.35)
        XCTAssertGreaterThan(full.rms, 0.018)
        XCTAssertTrue(full.left.allSatisfy(\.isFinite))
        patch.cables.removeAll { $0.target.module == mix.id && $0.target.index == 1 }
        fixture.audio.apply(patch)
        XCTAssertGreaterThan(try fixture.render(seconds: 0.30).rms, 0.012)
        patch.cables.removeAll { $0.source.module == mult.id }
        fixture.audio.apply(patch)
        _ = try fixture.render(seconds: 0.04)
        // Fold maps a zero input to zero, so no generator is left at the output.
        XCTAssertLessThan(try fixture.render(seconds: 0.15).rms, 0.0001)
    }

    func testAttenuverterQuantizerAndFeedbackStayFinite() throws {
        let offset = RackModule(.attenuverter, values: [1, 2])
        let quantizer = RackModule(.quantizer, values: [3])
        let output = RackModule(.output)
        var patch = Patch(name: "Feedback Probe", modules: [quantizer, output, offset])
        patch.connect(offset, 0, offset, 0)
        patch.connect(offset, 0, quantizer, 0)
        patch.connect(quantizer, 0, output, 0)
        let fixture = try OfflineRack(patch)
        let rendered = try fixture.render(seconds: 0.25)
        XCTAssertTrue(rendered.left.allSatisfy(\.isFinite))
        XCTAssertGreaterThan(rendered.rms, 0.7)
        XCTAssertLessThan(rendered.peak, 1)
    }

    func testEnvelopeFollowerComparatorAndLogicOpenSignalPath() throws {
        let osc = RackModule(.oscillator, values: [0])
        let follower = RackModule(.follower, values: [0.005, 0.08])
        let comparator = RackModule(.comparator, values: [0.28, 0.045])
        let keyboard = RackModule(.keyboard)
        let logic = RackModule(.logic)
        let envelope = RackModule(.envelope, values: [0.005, 0.04, 0.90, 0.065])
        let vca = RackModule(.vca)
        let out = RackModule(.output)
        var patch = Patch(name: "Gate Probe", modules: [vca, comparator, follower, out, logic, envelope, keyboard, osc])
        patch.connect(osc, 0, follower, 0)
        patch.connect(follower, 0, comparator, 0)
        patch.connect(comparator, 0, logic, 0)
        patch.connect(keyboard, 1, logic, 1)
        patch.connect(logic, 0, envelope, 0)
        patch.connect(envelope, 0, vca, 1)
        patch.connect(osc, 0, vca, 0)
        patch.connect(vca, 0, out, 0)
        let fixture = try OfflineRack(patch)

        XCTAssertLessThan(try fixture.render(seconds: 0.1).rms, 0.0001)
        fixture.audio.note(60, velocity: 100)
        XCTAssertGreaterThan(try fixture.render(seconds: 0.16).rms, 0.10)

        patch.cables.removeAll { $0.target.module == follower.id }
        fixture.audio.apply(patch)
        _ = try fixture.render(seconds: 0.25)
        XCTAssertLessThan(try fixture.render(seconds: 0.10).rms, 0.0001)
    }

    func testSampleAndHoldTracksClockEdgesAndPitchQuantizer() throws {
        let offset = RackModule(.attenuverter, values: [0, 0.49])
        let keyboard = RackModule(.keyboard)
        let hold = RackModule(.sampleHold)
        let quantizer = RackModule(.quantizer, values: [1])
        let oscillator = RackModule(.oscillator, values: [0])
        let output = RackModule(.output)
        var patch = Patch(name: "Quantizer Probe", modules: [offset, keyboard, hold, quantizer, oscillator, output])
        patch.connect(offset, 0, hold, 0)
        patch.connect(keyboard, 1, hold, 1)
        patch.connect(hold, 0, quantizer, 0)
        patch.connect(quantizer, 0, oscillator, 0)
        patch.connect(oscillator, 0, output, 0)
        let fixture = try OfflineRack(patch)

        XCTAssertEqual(try fixture.render(seconds: 0.25).frequency, 261.63, accuracy: 4.1)
        fixture.audio.note(60, velocity: 80)
        XCTAssertEqual(try fixture.render(seconds: 0.25).frequency, 349.23, accuracy: 4.1)
        patch.modules[0].values[1] = 0.96
        fixture.audio.apply(patch)
        XCTAssertEqual(try fixture.render(seconds: 0.25).frequency, 349.23, accuracy: 4.1)
        fixture.audio.note(60, velocity: 0)
        _ = try fixture.render(seconds: 0.05)
        fixture.audio.note(60, velocity: 80)
        XCTAssertEqual(try fixture.render(seconds: 0.25).frequency, 523.25, accuracy: 4.1)
    }

    func testEditingKeepsOscillatorPhaseAndReleasesDisconnectedInput() throws {
        let osc = RackModule(.oscillator, values: [0])
        let scope = RackModule(.scope)
        let out = RackModule(.output)
        var patch = Patch(name: "Retarget Probe", modules: [osc, scope, out])
        patch.connect(osc, 0, scope, 0)
        patch.connect(scope, 0, out, 0)
        let fixture = try OfflineRack(patch)
        let before = try fixture.render(seconds: 0.027)
        patch.modules.swapAt(0, 2)
        fixture.audio.apply(patch)
        let continued = try fixture.render(seconds: 0.027)
        let beforeEnd = try XCTUnwrap(before.left.last)
        let afterStart = try XCTUnwrap(continued.left.first)
        XCTAssertEqual(beforeEnd, afterStart, accuracy: 0.04)

        patch.cables.removeAll { $0.target.module == out.id }
        fixture.audio.apply(patch)
        XCTAssertLessThan(try fixture.render(seconds: 0.027).rms, 0.0001)
        XCTAssertGreaterThan(fixture.audio.scope(scope.id).map(abs).max() ?? 0, 0.8)
    }
}

@MainActor
private final class OfflineRack {
    let audio = RackAudio()
    let engine: AudioEngine
    let buffer: AVAudioPCMBuffer

    init(_ patch: Patch) throws {
        audio.apply(patch)
        engine = audio.makeEngine(forHardware: false)
        let format = try XCTUnwrap(engine.outputAudioFormat)
        try engine.avEngine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 512)
        try engine.start()
        buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 512))
    }

    func render(seconds: Double) throws -> Samples {
        var remaining = Int(seconds * RenderCore.sampleRate)
        var samples = Samples()
        while remaining > 0 {
            let count = min(remaining, 512)
            let result = try engine.avEngine.renderOffline(AVAudioFrameCount(count), to: buffer)
            guard result == .success, let channels = buffer.floatChannelData else {
                throw NSError(domain: "Relay offline render", code: result.rawValue)
            }
            let rendered = Int(buffer.frameLength)
            guard rendered > 0 else { throw NSError(domain: "Relay offline render returned no frames", code: 0) }
            samples.left.append(contentsOf: UnsafeBufferPointer(start: channels[0], count: rendered))
            samples.right.append(contentsOf: UnsafeBufferPointer(start: channels[1], count: rendered))
            remaining -= rendered
        }
        return samples
    }
}

private struct Samples {
    var left: [Float] = []
    var right: [Float] = []

    var rms: Float { sqrt(left.reduce(0) { $0 + $1 * $1 } / Float(max(left.count, 1))) }
    var peak: Float { max(left.map(abs).max() ?? 0, right.map(abs).max() ?? 0) }
    var sideDifference: Float {
        zip(left, right).reduce(0) { $0 + abs($1.0 - $1.1) } / Float(max(left.count, 1))
    }
    var frequency: Double {
        guard left.count > 2 else { return 0 }
        let crossings = zip(left, left.dropFirst()).count { $0 <= 0 && $1 > 0 }
        return Double(crossings) * RenderCore.sampleRate / Double(left.count)
    }
}

private extension Patch {
    mutating func connect(_ from: RackModule, _ output: Int, _ to: RackModule, _ input: Int) {
        let cable = PatchCable(source: Jack(module: from.id, index: output, isOutput: true),
                               target: Jack(module: to.id, index: input, isOutput: false),
                               color: .copper)
        precondition(permits(source: cable.source, target: cable.target))
        cables.append(cable)
    }
}
