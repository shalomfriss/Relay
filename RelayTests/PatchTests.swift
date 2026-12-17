import XCTest
@testable import Relay

final class PatchTests: XCTestCase {
    func testShippedPatchesRoundTripWithoutLosingCablesOrControls() throws {
        for preset in FactoryPatch.allCases {
            let patch = preset.make()
            let data = try JSONEncoder().encode(patch)
            let loaded = try JSONDecoder().decode(Patch.self, from: data).validated()
            XCTAssertEqual(loaded, patch)
        }
    }

    func testImportValidatesParametersAndPatchPoints() throws {
        let osc = RackModule(.oscillator)
        let clock = RackModule(.clock)
        var output = RackModule(.output)
        output.values = [900, -100, 50]
        let sink = Jack(module: output.id, index: 0, isOutput: false)
        let waveform = Jack(module: osc.id, index: 2, isOutput: true)
        let wrongSignal = Jack(module: clock.id, index: 1, isOutput: true)
        let absent = Jack(module: UUID(), index: 0, isOutput: true)
        let good = PatchCable(source: waveform, target: sink, color: .ochre)
        let patch = Patch(name: "   ", tempo: 999, modules: [osc, clock, output, osc],
                          cables: [PatchCable(source: wrongSignal, target: sink, color: .copper),
                                   PatchCable(source: absent, target: sink, color: .rose),
                                   good, PatchCable(source: waveform, target: sink, color: .aqua)])
        let valid = try patch.validated()
        XCTAssertEqual(valid.name, "Untitled Patch")
        XCTAssertEqual(valid.tempo, 300)
        XCTAssertEqual(valid.modules.count, 3)
        XCTAssertEqual(valid.modules[2].values, [1, -1])
        XCTAssertEqual(valid.cables, [good])
    }
}
