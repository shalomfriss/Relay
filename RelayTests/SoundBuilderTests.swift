import XCTest
@testable import Relay

final class SoundBuilderTests: XCTestCase {
    func testExplicitPromptSettingsProduceAnEditablePatch() throws {
        let request = SoundPrompt("Dark dubstep bass at 140 BPM in F minor, bandpass at 660 Hz, 5 Hz LFO, no drums")
        let plan = request.localPlan()
        XCTAssertEqual(plan.tempo, 140)
        XCTAssertEqual(plan.transpose, 5)
        XCTAssertEqual(plan.filter, .bandpass)
        XCTAssertEqual(plan.cutoff, 660)
        XCTAssertEqual(plan.rate, 5)
        XCTAssertEqual(plan.rhythm, .none)
        let patch = try SoundPatchBuilder.make(plan).validated()
        let filter = try XCTUnwrap(patch.modules.first { $0.kind == .filter })
        let lfo = try XCTUnwrap(patch.modules.first { $0.kind == .lfo })
        XCTAssertEqual(filter.values[0], 660)
        XCTAssertEqual(lfo.values[0], 5)
        XCTAssertTrue(patch.cables.contains { $0.source.module == filter.id && $0.source.index == 1 })
        XCTAssertTrue(patch.cables.contains { $0.source.module == lfo.id && $0.target.module == filter.id })
    }

    func testPadAndPercussionRequestsProduceDifferentSignalGraphs() throws {
        let pad = SoundPrompt("Airy MIDI pad with triangle waves, 700 ms attack, 2 seconds release, no delay").localPlan()
        let padPatch = try SoundPatchBuilder.make(pad).validated()
        XCTAssertEqual(pad.attack, 0.7)
        XCTAssertEqual(pad.release, 2)
        XCTAssertEqual(pad.wave, .triangle)
        XCTAssertEqual(pad.mode, .keyboard)
        XCTAssertTrue(padPatch.modules.contains { $0.kind == .keyboard })
        XCTAssertTrue(padPatch.modules.contains { $0.kind == .reverb })
        XCTAssertFalse(padPatch.modules.contains { $0.kind == .delay })

        let kick = SoundPrompt("A punchy kick at 126 BPM").localPlan()
        let kickPatch = try SoundPatchBuilder.make(kick).validated()
        XCTAssertEqual(kickPatch.tempo, 126)
        XCTAssertFalse(kickPatch.modules.contains { $0.kind == .oscillator })
        let drums = try XCTUnwrap(kickPatch.modules.first { $0.kind == .drums }?.drums)
        XCTAssertGreaterThan(drums.hitMask(.kick), 0)
        XCTAssertEqual(drums.hitMask(.snare), 0)
    }
}
