import SwiftUI

@main
struct MetaScrubApp: App {
    @StateObject private var session = PhotoSession()

    var body: some Scene {
        WindowGroup {
            TabView {
                InspectView()
                    .tabItem { Label("Inspect", systemImage: "magnifyingglass") }
                ScrubView()
                    .tabItem { Label("Scrub", systemImage: "eraser.line.dashed") }
                ConvertView()
                    .tabItem { Label("Convert", systemImage: "arrow.triangle.2.circlepath") }
            }
            .environmentObject(session)
        }
    }
}
