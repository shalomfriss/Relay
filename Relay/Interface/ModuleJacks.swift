import SwiftUI

struct ModuleJacks: View {
    let store: RackStore
    let module: RackModule
    let dragChanged: (Jack, CGPoint) -> Void
    let dragEnded: (Jack, CGPoint) -> Void

    var body: some View {
        VStack(spacing: 1) {
            JackStrip(ports: module.kind.spec.inputs, output: false, store: store,
                      module: module, dragChanged: dragChanged, dragEnded: dragEnded)
            JackStrip(ports: module.kind.spec.outputs, output: true, store: store,
                      module: module, dragChanged: dragChanged, dragEnded: dragEnded)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 3)
        .background(.black.opacity(0.25))
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.brass.opacity(0.25)).frame(height: 1)
                .allowsHitTesting(false)
        }
    }
}

private struct JackStrip: View {
    let ports: [PortSpec]
    let output: Bool
    let store: RackStore
    let module: RackModule
    let dragChanged: (Jack, CGPoint) -> Void
    let dragEnded: (Jack, CGPoint) -> Void

    var body: some View {
        HStack(spacing: 1) {
            if ports.isEmpty {
                Spacer()
            } else {
                ForEach(Array(ports.enumerated()), id: \.offset) { index, port in
                    JackView(store: store, jack: Jack(module: module.id, index: index, isOutput: output),
                             spec: port, dragChanged: dragChanged, dragEnded: dragEnded)
                }
            }
        }
        .frame(height: 29)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(output ? "Outputs" : "Inputs")
    }
}
