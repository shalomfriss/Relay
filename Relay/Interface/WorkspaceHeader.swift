import SwiftUI

struct WorkspaceHeader: View {
    let store: RackStore
    let rename: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Button {
                store.showSidebar.toggle()
            } label: {
                Image(systemName: "sidebar.left").frame(width: 14)
            }
            .buttonStyle(RackControlStyle())
            .accessibilityLabel(store.showSidebar ? "Hide patch library" : "Show patch library")
            .help(store.showSidebar ? "Hide patch library" : "Show patch library")
            .padding(.trailing, 5)
            VStack(alignment: .leading, spacing: 4) {
                Button(action: rename) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(store.patch.name)
                            .font(.system(size: 28, weight: .semibold))
                            .lineLimit(1)
                        Image(systemName: "pencil")
                            .font(.system(size: 10)).foregroundStyle(Theme.muted)
                    }
                    .foregroundStyle(Theme.text)
                }
                .buttonStyle(.plain)
                .help("Rename patch")
                .accessibilityLabel("Rename patch, \(store.patch.name)")
                Text("\(store.patch.modules.count) MODULES  /  \(store.patch.cables.count) CONNECTIONS")
                    .font(Theme.mono(10)).tracking(0.9)
                    .foregroundStyle(Theme.muted)
                    .contentTransition(.numericText())
            }
            Spacer(minLength: 10)
            ViewThatFits(in: .horizontal) {
                RackMasterPanel(store: store).fixedSize()
                RackMasterPanel(store: store, includesFrequency: false).fixedSize()
            }
            .padding(.trailing, 8)
            Button(action: store.undo) {
                Image(systemName: "arrow.uturn.backward").frame(width: 12)
                    .opacity(store.canUndo ? 1 : 0.35)
            }
            .buttonStyle(RackControlStyle())
            .accessibilityLabel("Undo")
            .help("Undo · ⌘Z")
            .disabled(!store.canUndo)
            Button {
                store.showCables.toggle()
            } label: {
                Label("Cables", systemImage: store.showCables ? "cable.connector" : "eye.slash")
            }
            .buttonStyle(RackControlStyle(selected: store.showCables))
            .help(store.showCables ? "Hide patch cables" : "Show patch cables")
            .accessibilityAddTraits(store.showCables ? .isSelected : [])
            Button {
                store.showKeyboard.toggle()
            } label: {
                Image(systemName: "pianokeys").frame(width: 15)
            }
            .buttonStyle(RackControlStyle(selected: store.showKeyboard))
            .accessibilityLabel("On-screen keyboard")
            .accessibilityAddTraits(store.showKeyboard ? .isSelected : [])
            .help("Toggle on-screen keyboard · ⌘K")
        }
        .padding(.horizontal, 23)
        .padding(.vertical, 10)
        .frame(minHeight: 82)
    }
}
