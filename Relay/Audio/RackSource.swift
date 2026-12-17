import AudioKit
import AVFoundation

final class RackSource: Node {
    let avAudioNode: AVAudioNode
    let outputFormat: AVAudioFormat
    let connections: [any Node] = []

    init(core: RenderCore) {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: RenderCore.sampleRate, channels: 2) else {
            preconditionFailure("Unable to create the stereo render format.")
        }
        outputFormat = format
        avAudioNode = AVAudioSourceNode(format: format) { silence, _, frames, buffers in
            silence.pointee = false
            return core.render(buffers, frames: frames)
        }
    }
}
