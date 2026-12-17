import SwiftUI

struct ModulePanel: View {
    let store: RackStore
    let module: RackModule
    let code: String
    let compact: Bool
    let lifted: Bool
    let moveChanged: (RackModule, RackPointer) -> Void
    let moveEnded: (RackModule, RackPointer) -> Void
    let moveCancelled: (UUID) -> Void
    let dragChanged: (Jack, CGPoint) -> Void
    let dragEnded: (Jack, CGPoint) -> Void

    var body: some View {
        let spec = module.kind.spec
        VStack(spacing: 0) {
            RackModuleHeader(store: store, module: module, code: code, compact: compact,
                             moveChanged: moveChanged, moveEnded: moveEnded, moveCancelled: moveCancelled)
            VStack(spacing: compact ? 4 : 5) {
                ModuleDisplay(module: module, store: store)
                    .frame(height: screenHeight - (compact ? 9 : 0))
                if !spec.parameters.isEmpty {
                    ModuleParameters(store: store, module: module)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 7)
            ModuleJacks(store: store, module: module, dragChanged: dragChanged, dragEnded: dragEnded)
        }
        .background { PanelFinish(group: spec.group) }
        .overlay {
            RoundedRectangle(cornerRadius: 4)
                .strokeBorder(lifted ? Theme.copper.opacity(0.80) : Theme.brass.opacity(0.33),
                              lineWidth: lifted ? 1.5 : 1)
                .allowsHitTesting(false)
        }
        .clipShape(.rect(cornerRadius: 4))
        .shadow(color: .black.opacity(0.68), radius: lifted ? 10 : 3, x: 0, y: lifted ? 6 : 2)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(code + ", " + spec.name)
    }

    private var screenHeight: CGFloat {
        switch module.kind {
        case .scope, .sequencer, .drums: 79
        default: module.kind.spec.parameters.isEmpty ? 123 : module.kind.spec.parameters.count > 2 ? 44 : 67
        }
    }
}
