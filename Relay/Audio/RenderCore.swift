import AVFoundation

/// The C++ core owns a single-producer graph mailbox and a single render consumer.
final class RenderCore: @unchecked Sendable {
    static let sampleRate = 48_000.0
    let handle: OpaquePointer

    init() {
        guard let handle = relay_create(Self.sampleRate) else {
            preconditionFailure("Unable to allocate the audio render core.")
        }
        self.handle = handle
    }

    deinit { relay_destroy(handle) }

    func render(_ buffers: UnsafeMutablePointer<AudioBufferList>, frames: UInt32) -> OSStatus {
        let list = UnsafeMutableAudioBufferListPointer(buffers)
        guard list.count == 2,
              let left = list[0].mData?.assumingMemoryBound(to: Float.self),
              let right = list[1].mData?.assumingMemoryBound(to: Float.self) else {
            return kAudio_ParamError
        }
        relay_render(handle, left, right, frames)
        return noErr
    }
}
