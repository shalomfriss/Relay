import SwiftUI

struct RackCommands: Commands {
    let store: RackStore

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Patch") { store.load(.empty) }
                .keyboardShortcut("n")
            Button("Open Patch…") { store.showOpen = true }
                .keyboardShortcut("o")
            Button("Save Patch…") { store.showSave = true }
                .keyboardShortcut("s")
        }
        CommandGroup(replacing: .undoRedo) {
            Button("Undo", action: store.undo).keyboardShortcut("z").disabled(!store.canUndo)
            Button("Redo", action: store.redo).keyboardShortcut("z", modifiers: [.command, .shift])
                .disabled(!store.canRedo)
        }
        CommandMenu("Rack") {
            Button(store.isPlaying ? "Stop Transport" : "Play Transport", action: store.togglePlayback)
            Button("All Notes Off", action: store.panic)
                .keyboardShortcut(".", modifiers: [.command, .shift])
            Divider()
            Button("Build a Sound…") { store.showSoundBuilder = true }
                .keyboardShortcut("b", modifiers: [.command, .shift])
            Button("Add Module…") { store.showLibrary = true }
                .keyboardShortcut("l")
            Button(store.showKeyboard ? "Hide Keyboard" : "Show Keyboard") { store.showKeyboard.toggle() }
                .keyboardShortcut("k")
            Button(store.showCables ? "Hide Cables" : "Show Cables") { store.showCables.toggle() }
                .keyboardShortcut("j")
            Menu("New Cable Color") {
                Button("By Signal") { store.cableColor = nil }
                ForEach(CableColor.allCases, id: \.self) { color in
                    Button(color.label) { store.cableColor = color }
                }
            }
        }
        CommandGroup(replacing: .help) {
            Button("Relay Patching Guide") { store.showHelp = true }
        }
    }
}
