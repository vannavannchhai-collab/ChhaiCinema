import SwiftUI

@main
struct ChhaiCinemaApp: App {
    @StateObject private var store = MovieStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
