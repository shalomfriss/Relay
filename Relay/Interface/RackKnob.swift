import SwiftUI

struct RackKnob: View {
    let spec: ParameterSpec
    let value: Double
    let ink: Color
    let begin: () -> Void
    let change: (Double, Bool) -> Void
    let end: () -> Void

    @State private var dragValue: Double?
    @State private var showingValue = false

    var body: some View {
        let position = spec.position(value)
        VStack(spacing: 2) {
            if spec.options.isEmpty {
                KnobDial(position: position, ink: ink)
                    .frame(width: 37, height: 33)
                    .contentShape(Rectangle())
                    .gesture(drag)
                    .onTapGesture(count: 2) { change(spec.initial, true) }
                    .focusable(interactions: .edit)
                    .onKeyPress(.upArrow) {
                        adjust(1)
                        return .handled
                    }
                    .onKeyPress(.downArrow) {
                        adjust(-1)
                        return .handled
                    }
            } else {
                let shown = spec.display(value)
                Menu {
                    ForEach(Array(spec.options.enumerated()), id: \.offset) { index, name in
                        Button {
                            change(Double(index), true)
                        } label: {
                            if Double(index) == value { Label(name, systemImage: "checkmark") }
                            else { Text(name) }
                        }
                    }
                } label: {
                    Text(shown)
                        .font(Theme.mono(8, .semibold))
                        .foregroundStyle(ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.64)
                        .padding(.horizontal, 3)
                        .frame(maxWidth: 74, minHeight: 22)
                        .background(.black.opacity(0.31), in: .rect(cornerRadius: 4))
                        .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(ink.opacity(0.29)) }
                }
                .menuIndicator(.hidden)
                .menuStyle(.borderlessButton)
                .frame(height: 33)
                .help("Change \(spec.name)")
            }
            Text(showingValue && spec.options.isEmpty ? spec.display(value) : spec.name.uppercased())
                .font(Theme.mono(8, .semibold))
                .foregroundStyle(showingValue ? ink : Theme.secondary)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .onHover { showingValue = $0 }
        .accessibilityElement(children: spec.options.isEmpty ? .ignore : .contain)
        .accessibilityLabel(spec.name)
        .accessibilityValue(spec.display(value))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: adjust(1)
            case .decrement: adjust(-1)
            @unknown default: break
            }
        }
        .help("\(spec.name) · \(spec.display(value))")
        .contextMenu {
            Button("Reset \(spec.name)") { change(spec.initial, true) }
        }
    }

    private func adjust(_ direction: Double) {
        if spec.integral {
            change(spec.clamp(value + direction), true)
        } else {
            change(spec.value(at: spec.position(value) + direction * 0.025), true)
        }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { drag in
                if dragValue == nil {
                    dragValue = spec.position(value)
                    begin()
                }
                guard let dragValue else { return }
                let fine = NSEvent.modifierFlags.contains(.shift) ? 4.0 : 1
                let offset = (drag.translation.width * 0.38 - drag.translation.height) / (105 * fine)
                change(spec.value(at: dragValue + offset), false)
            }
            .onEnded { _ in
                dragValue = nil
                end()
            }
    }
}
