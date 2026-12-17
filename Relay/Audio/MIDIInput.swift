import CoreMIDI

@MainActor
final class MIDIInput {
    enum Message: Sendable {
        case note(number: UInt8, velocity: UInt8, channel: UInt8, source: MIDIEndpointRef)
        case silence(channel: UInt8, source: MIDIEndpointRef)
    }

    private var client = MIDIClientRef()
    private var port = MIDIPortRef()
    private var connected: Set<MIDIEndpointRef> = []
    var onSourcesChanged: ((Set<MIDIEndpointRef>) -> Void)?

    deinit {
        if port != 0 { MIDIPortDispose(port) }
        if client != 0 { MIDIClientDispose(client) }
    }

    func start(continuation: AsyncStream<Message>.Continuation) {
        guard client == 0 else { return }
        let status = MIDIClientCreateWithBlock("Relay" as CFString, &client) { @Sendable [weak self] notification in
            switch notification.pointee.messageID {
            case .msgSetupChanged, .msgObjectAdded, .msgObjectRemoved:
                Task { @MainActor in self?.updateSources() }
            default: break
            }
        }
        guard status == noErr else {
            client = 0
            continuation.finish()
            return
        }

        let opened = MIDIInputPortCreateWithProtocol(client, "Relay MIDI In" as CFString, ._1_0, &port) { @Sendable eventList, context in
            let source = MIDIEndpointRef(truncatingIfNeeded: UInt(bitPattern: context))
            var sink = ReceiveContext(source: source, continuation: continuation)
            withUnsafeMutablePointer(to: &sink) { pointer in
                MIDIEventListForEachEvent(eventList, Self.receive, pointer)
            }
        }
        guard opened == noErr else {
            MIDIClientDispose(client)
            client = 0
            continuation.finish()
            return
        }
        updateSources()
    }

    private struct ReceiveContext {
        let source: MIDIEndpointRef
        let continuation: AsyncStream<Message>.Continuation
    }

    private nonisolated static let receive: MIDIEventVisitor = { context, _, message in
        guard let context, message.type.rawValue == 2 else { return }
        let sink = context.assumingMemoryBound(to: ReceiveContext.self).pointee
        let voice = message.channelVoice1
        switch voice.status.rawValue {
        case 8:
            sink.continuation.yield(.note(number: voice.note.number, velocity: 0,
                                          channel: voice.channel, source: sink.source))
        case 9:
            sink.continuation.yield(.note(number: voice.note.number, velocity: voice.note.velocity,
                                          channel: voice.channel, source: sink.source))
        case 11 where voice.controlChange.index == 120 || voice.controlChange.index == 123:
            sink.continuation.yield(.silence(channel: voice.channel, source: sink.source))
        default: break
        }
    }

    private func updateSources() {
        guard port != 0 else { return }
        let available = Set((0..<MIDIGetNumberOfSources()).map(MIDIGetSource)).subtracting([0])
        for source in connected.subtracting(available) {
            MIDIPortDisconnectSource(port, source)
            connected.remove(source)
        }
        for source in available.subtracting(connected) {
            if MIDIPortConnectSource(port, source, UnsafeMutableRawPointer(bitPattern: UInt(source))) == noErr {
                connected.insert(source)
            }
        }
        onSourcesChanged?(connected)
    }
}
