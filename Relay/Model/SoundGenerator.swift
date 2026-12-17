import Foundation

enum SoundGenerator {
    struct Result {
        let patch: Patch
        let engine: Engine
    }

    enum Engine: String {
        case onDevice = "On-device AI"
        case local = "Local sound builder"
    }

    enum PromptError: LocalizedError {
        case empty

        var errorDescription: String? { "Describe the sound you want to build." }
    }

    static var availableEngine: Engine {
        if #available(macOS 26, *), OnDeviceSoundDesigner.available { return .onDevice }
        return .local
    }

    static func generate(_ description: String) async throws -> Result {
        let prompt = SoundPrompt(description)
        guard !prompt.original.isEmpty else { throw PromptError.empty }
        if #available(macOS 26, *), OnDeviceSoundDesigner.available {
            do {
                let plan = try await OnDeviceSoundDesigner.plan(for: prompt)
                try Task.checkCancellation()
                return Result(patch: try SoundPatchBuilder.make(plan).validated(), engine: .onDevice)
            } catch {
                try Task.checkCancellation()
            }
        }
        return Result(patch: try SoundPatchBuilder.make(prompt.localPlan()).validated(), engine: .local)
    }
}
