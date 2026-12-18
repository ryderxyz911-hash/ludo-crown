import SwiftUI

@main
struct LudoCrownApp: App {
    @State private var store = PlayerProfileStore()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(store)
        }
    }
}
