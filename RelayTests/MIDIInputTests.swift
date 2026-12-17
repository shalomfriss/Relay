import CoreMIDI
import XCTest
@testable import Relay

@MainActor
final class MIDIInputTests: XCTestCase {
    func testVirtualMIDIEndpointDeliversNotesAndAllNotesOffInOrder() async throws {
        var client = MIDIClientRef()
        XCTAssertEqual(MIDIClientCreateWithBlock("Relay MIDI Tests" as CFString, &client, nil), noErr)
        defer { MIDIClientDispose(client) }
        var source = MIDIEndpointRef()
        XCTAssertEqual(MIDISourceCreateWithProtocol(client, "Relay Test Controller" as CFString, ._1_0, &source), noErr)
        defer { MIDIEndpointDispose(source) }

        let input = MIDIInput()
        let (stream, continuation) = AsyncStream.makeStream(of: MIDIInput.Message.self)
        defer { continuation.finish() }
        let connected = expectation(description: "The input discovers the virtual controller")
        connected.assertForOverFulfill = false
        input.onSourcesChanged = { sources in
            if sources.contains(source) { connected.fulfill() }
        }
        input.start(continuation: continuation)
        await fulfillment(of: [connected], timeout: 2)

        let received = expectation(description: "Notes and controller received in order")
        var log: [[UInt32]] = []
        let collect = Task {
            for await message in stream {
                switch message {
                case let .note(number, velocity, channel, endpoint):
                    log.append([UInt32(number), UInt32(velocity), UInt32(channel), endpoint])
                case let .silence(channel, endpoint):
                    log.append([UInt32(channel), endpoint])
                }
                if log.count == 3 {
                    received.fulfill()
                    break
                }
            }
        }
        defer { collect.cancel() }

        var list = MIDIEventList()
        let packet = MIDIEventListInit(&list, ._1_0)
        let messages: [UInt32] = [MIDI1UPNoteOn(0, 2, 64, 110), MIDI1UPNoteOff(0, 2, 64, 0),
                                  MIDI1UPControlChange(0, 2, 123, 0)]
        let added = messages.withUnsafeBufferPointer { words -> UnsafeMutablePointer<MIDIEventPacket>? in
            guard let base = words.baseAddress else { return nil }
            return MIDIEventListAdd(&list, MemoryLayout<MIDIEventList>.size, packet, 0, words.count, base)
        }
        XCTAssertNotNil(added)
        XCTAssertEqual(MIDIReceivedEventList(source, &list), noErr)
        await fulfillment(of: [received], timeout: 2)
        XCTAssertEqual(log, [[64, 110, 2, source], [64, 0, 2, source], [2, source]])
    }
}
