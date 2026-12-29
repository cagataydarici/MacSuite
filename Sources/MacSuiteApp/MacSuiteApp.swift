import SwiftUI

@main
struct MacSuiteApp: App {
    @StateObject private var model = AppModel()
    @StateObject private var menuBarModel = MenuBarModel()

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView()
                .environmentObject(model)
        }
        .defaultSize(width: 1120, height: 740)

        MenuBarExtra {
            MenuBarPanel()
                .environmentObject(model)
                .environmentObject(menuBarModel)
        } label: {
            MenuBarLabel(model: menuBarModel)
        }
        .menuBarExtraStyle(.window)
    }
}
