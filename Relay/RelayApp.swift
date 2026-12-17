import SwiftUI

@main
struct RelayApp: App {
    @State private var store = RackStore()

    var body: some Scene {
        Window("Relay", id: "rack") {
            RackWorkspace(store: store)
                .preferredColorScheme(.dark)
        }
        .defaultSize(width: 1460, height: 810)
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .commands {
            RackCommands(store: store)
        }
    }
}
