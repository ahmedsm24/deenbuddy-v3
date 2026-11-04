import DeenBuddyKit
import SwiftUI

@main
struct DeenBuddyApp: App {
    @State private var model: AppModel

    init() {
        let configuration = LaunchConfiguration.current()
        _model = State(initialValue: AppModel(dataStack: LocalDataStack(rootDirectory: configuration.dataRoot)))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
        }
    }
}
