import SwiftUI

struct ModuleMenu: View {
    let store: RackStore
    let module: RackModule
    @State private var showDetails = false

    var body: some View {
        Menu {
            Button("About \(module.kind.spec.name)", systemImage: "info.circle") { showDetails = true }
            Divider()
            Button("Move Earlier", systemImage: "arrow.left") { store.move(module.id, direction: -1) }
                .disabled(!store.canMove(module.id, direction: -1))
            Button("Move Later", systemImage: "arrow.right") { store.move(module.id, direction: 1) }
                .disabled(!store.canMove(module.id, direction: 1))
            Divider()
            Button("Duplicate Module", systemImage: "square.on.square") { store.duplicate(module.id) }
                .disabled(store.patch.modules.count >= RelayModuleLimit)
            Divider()
            Button("Remove Module", systemImage: "minus.circle", role: .destructive) { store.remove(module.id) }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Theme.secondary)
                .frame(width: 18, height: 16)
                .background(.black.opacity(0.23), in: .rect(cornerRadius: 4))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel("\(module.kind.spec.name) options")
        .help("Module options")
        .alert(module.kind.spec.name, isPresented: $showDetails) {
            Button("Done", role: .cancel) {}
        } message: {
            Text(module.kind.spec.description)
        }
    }
}
