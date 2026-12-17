import SwiftUI
import UniformTypeIdentifiers

struct PatchDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]

    var patch: Patch

    init(patch: Patch) {
        self.patch = patch
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        patch = try JSONDecoder().decode(Patch.self, from: data).validated()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return FileWrapper(regularFileWithContents: try encoder.encode(patch))
    }
}
