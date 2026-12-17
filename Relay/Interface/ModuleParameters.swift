import SwiftUI

struct ModuleParameters: View {
    let store: RackStore
    let module: RackModule

    var body: some View {
        let spec = module.kind.spec
        let count = module.kind == .drums ? 4 : 2
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: count), spacing: 1) {
            ForEach(Array(spec.parameters.enumerated()), id: \.offset) { index, parameter in
                RackKnob(spec: parameter, value: module.values[index], ink: spec.group.ink,
                         begin: store.beginGesture, change: { value, record in
                    store.setParameter(module.id, index: index, value: value, record: record)
                }, end: store.endGesture)
            }
        }
    }
}
