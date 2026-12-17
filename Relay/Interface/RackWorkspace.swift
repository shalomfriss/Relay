import SwiftUI

struct RackWorkspace: View {
    @Bindable var store: RackStore
    @State private var showRename = false
    @State private var title = ""

    var body: some View {
        VStack(spacing: 0) {
            TransportBar(store: store, openPatch: { store.showOpen = true }, savePatch: { store.showSave = true })
            HStack(spacing: 0) {
                if store.showSidebar { PatchSidebar(store: store) }
                VStack(spacing: 0) {
                    WorkspaceHeader(store: store, rename: showPatchName)
                    RackView(store: store)
                    if store.showKeyboard {
                        KeyboardDock(store: store)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            StatusBar(store: store)
        }
        .background(Theme.background)
        .background(ComputerKeyboard(store: store).frame(width: 0, height: 0))
        .frame(minWidth: 1130, minHeight: 720)
        .sheet(isPresented: $store.showLibrary) { ModuleLibrary(store: store) }
        .sheet(isPresented: $store.showSoundBuilder) { SoundBuilderSheet(store: store) }
        .sheet(isPresented: $store.showHelp) { PatchingGuide() }
        .fileImporter(isPresented: $store.showOpen, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url): store.importPatch(from: url)
            case .failure(let error): store.error = error.localizedDescription
            }
        }
        .fileExporter(isPresented: $store.showSave, document: PatchDocument(patch: store.patch),
                      contentType: .json, defaultFilename: exportName) { result in
            switch result {
            case .success: store.notice = "Patch saved"
            case .failure(let error): store.error = error.localizedDescription
            }
        }
        .alert("Rename Patch", isPresented: $showRename) {
            TextField("Patch name", text: $title)
            Button("Rename") { store.rename(title) }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Relay", isPresented: Binding(
            get: { store.error != nil },
            set: { if !$0 { store.error = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.error ?? "")
        }
        .task { store.start() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
            store.releaseKeys(origin: 0)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
            store.flushSession()
        }
    }

    private var exportName: String {
        store.patch.name.replacing("/", with: "-").replacing(":", with: "-")
    }

    private func showPatchName() {
        title = store.patch.name
        showRename = true
    }
}
