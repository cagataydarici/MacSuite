import SwiftUI

@main
struct MacSuiteApp: App {
    @StateObject private var model = AppModel()
    @StateObject private var menuBarModel = MenuBarModel()
    @StateObject private var settings = AppSettings.shared

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView()
                .environmentObject(model)
                .environmentObject(settings)
                .preferredColorScheme(settings.appearance.colorScheme)
                .task { settings.applyActivationPolicy() }
        }
        .defaultSize(width: 1120, height: 740)

        MenuBarExtra {
            MenuBarPanel()
                .environmentObject(model)
                .environmentObject(menuBarModel)
                .environmentObject(settings)
        } label: {
            MenuBarLabel(model: menuBarModel)
        }
        .menuBarExtraStyle(.window)
    }
}
