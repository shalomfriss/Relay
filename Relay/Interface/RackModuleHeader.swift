import SwiftUI

struct RackModuleHeader: View {
    let store: RackStore
    let module: RackModule
    let code: String
    let compact: Bool
    let moveChanged: (RackModule, RackPointer) -> Void
    let moveEnded: (RackModule, RackPointer) -> Void
    let moveCancelled: (UUID) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(code)
                    .font(Theme.mono(17, .bold))
                    .tracking(0.9)
                    .foregroundStyle(module.kind.spec.group.ink)
                Text(module.kind.spec.name)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: compact ? 28 : 33, alignment: .topLeading)
            .contentShape(Rectangle())
            .overlay {
                RackDragRegion(showsGrabCursor: true,
                               changed: { moveChanged(module, $0) },
                               ended: { moveEnded(module, $0) },
                               cancelled: { moveCancelled(module.id) })
                    .accessibilityHidden(true)
            }
            .help("Drag to move \(module.kind.spec.name)")
            .accessibilityHint("Use module options to move this module earlier or later")
            ModuleMenu(store: store, module: module)
        }
        .padding(.horizontal, 10)
        .padding(.top, 9)
        .padding(.bottom, 7)
        .frame(height: compact ? 46 : 50, alignment: .topLeading)
        .accessibilityElement(children: .contain)
    }
}
