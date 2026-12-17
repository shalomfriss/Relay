import SwiftUI

/// Resolves the socket anchors in panel-local space, independent of the module's rack position.
struct JackOffsets: PreferenceKey {
    static let defaultValue: [Jack: CGPoint] = [:]

    static func reduce(value: inout [Jack: CGPoint], nextValue: () -> [Jack: CGPoint]) {
        value.merge(nextValue(), uniquingKeysWith: { _, newest in newest })
    }
}
