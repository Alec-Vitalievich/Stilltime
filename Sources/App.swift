import SwiftUI

@main
struct Stilltime: App {
    private let initial = Result { try Installer.initialScene() }

    var body: some SwiftUI.Scene {
        Window("Stilltime", id: "editor") {
            switch initial {
            case .success(let pair):
                Editor(scene: pair.0, installed: pair.1).ignoresSafeArea()
            case .failure(let error):
                Text(error.localizedDescription).padding(40)
            }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .commands { CommandGroup(replacing: .newItem) {} }
    }
}
