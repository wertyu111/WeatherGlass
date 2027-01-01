import SwiftUI

@main
struct WeatherGlassApp: App {
    @StateObject private var store = WeatherStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
