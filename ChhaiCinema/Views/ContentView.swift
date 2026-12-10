import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: MovieStore
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label("Movies", systemImage: "film.stack")
                }
                .tag(0)

            UploadView()
                .tabItem {
                    Label("Upload", systemImage: "plus.circle.fill")
                }
                .tag(1)
        }
        .tint(.red)
        .task {
            await store.fetchMovies()
        }
    }
}
