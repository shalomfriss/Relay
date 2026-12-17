import SwiftUI

struct JackView: View {
    let store: RackStore
    let jack: Jack
    let spec: PortSpec
    let dragChanged: (Jack, CGPoint) -> Void
    let dragEnded: (Jack, CGPoint) -> Void
    @State private var hovering = false

    var body: some View {
        let connections = store.connections(jack)
        let pending = store.pendingJack
        let selected = pending == jack
        let compatible = pending.map { store.compatible($0, jack) } ?? false
        let accent = (connections.last?.color ?? .standard(for: spec.signal)).paint
        Button {
            store.choose(jack)
        } label: {
            VStack(spacing: 2) {
                Text(spec.name)
                    .font(Theme.mono(8, .semibold))
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                JackSocket(accent: accent, plugged: !connections.isEmpty,
                           lit: selected || compatible || hovering, output: jack.isOutput)
                    .frame(width: 18, height: 18)
                    .anchorPreference(key: JackCenters.self, value: .center) { [jack: $0] }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 29)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .overlay {
            RackDragRegion(click: { store.choose(jack) },
                           changed: { dragChanged(jack, $0.location) },
                           ended: { dragEnded(jack, $0.location) })
                .accessibilityHidden(true)
        }
        .accessibilityLabel("\(spec.name), \(spec.signal.rawValue) \(jack.isOutput ? "output" : "input")")
        .accessibilityValue(connections.isEmpty ? "Unpatched" : "\(connections.count) connected")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .help("\(spec.name) · \(spec.signal.rawValue) \(jack.isOutput ? "output" : "input")")
        .contextMenu {
            if !connections.isEmpty {
                Button(connections.count > 1 ? "Unplug All" : "Unplug") { store.disconnect(jack) }
                if connections.count > 1 {
                    ForEach(connections) { cable in
                        Button("Unplug → \(targetName(cable.target))") { store.removeCable(cable.id) }
                    }
                }
                Menu("Cable Color") {
                    ForEach(CableColor.allCases, id: \.self) { color in
                        Button(color.label) { store.recolor(jack, color) }
                    }
                }
            } else {
                Button("Select Jack") { store.choose(jack) }
            }
        }
    }

    private func targetName(_ jack: Jack) -> String {
        let module = store.patch.modules.first { $0.id == jack.module }
        let name = store.patch.spec(for: jack)?.name ?? "Input"
        return (module?.kind.spec.code ?? "Module") + " " + name
    }
}

struct JackCenters: PreferenceKey {
    static let defaultValue: [Jack: Anchor<CGPoint>] = [:]

    static func reduce(value: inout [Jack: Anchor<CGPoint>], nextValue: () -> [Jack: Anchor<CGPoint>]) {
        value.merge(nextValue(), uniquingKeysWith: { _, newest in newest })
    }
}
