import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: MovieStore
    @State private var searchText = ""
    @State private var selectedCategory: MovieCategory = .all
    @State private var selectedMovie: Movie?

    private var filteredMovies: [Movie] {
        store.movies.filter { movie in
            let matchesCategory = selectedCategory == .all || movie.category.lowercased() == selectedCategory.rawValue.lowercased()
            let matchesSearch = searchText.isEmpty ||
                movie.title.localizedCaseInsensitiveContains(searchText) ||
                movie.description.localizedCaseInsensitiveContains(searchText)
            return matchesCategory && matchesSearch
        }
    }

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let featured = filteredMovies.first, searchText.isEmpty && selectedCategory == .all {
                        FeaturedHeroCard(movie: featured) {
                            selectedMovie = featured
                        }
                        .padding(.horizontal)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(MovieCategory.allCases) { category in
                                Button {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        selectedCategory = category
                                    }
                                } label: {
                                    Text(category.rawValue)
                                        .font(.subheadline.weight(.semibold))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.red : Color(.systemGray5))
                                        .foregroundColor(.white)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    if store.isLoading && store.movies.isEmpty {
                        ProgressView("Loading movies...")
                            .frame(maxWidth: .infinity, minHeight: 240)
                    } else if let err = store.errorMessage, store.movies.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.largeTitle)
                                .foregroundColor(.orange)
                            Text(err)
                                .font(.footnote)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                            Button("Retry") {
                                Task { await store.fetchMovies() }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.red)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, minHeight: 240)
                    } else if filteredMovies.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "film")
                                .font(.system(size: 40))
                                .foregroundColor(.secondary)
                            Text("No movies found")
                                .font(.headline)
                            Text("Tap the Upload tab to add your first movie.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 240)
                    } else {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(filteredMovies) { movie in
                                MovieGridCard(movie: movie)
                                    .onTapGesture {
                                        selectedMovie = movie
                                    }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("ChhaiCinema")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Image("AppLogo")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 28, height: 28)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
            }
            .searchable(text: $searchText, prompt: "Search movies or dramas...")
            .refreshable {
                await store.fetchMovies()
            }
            .navigationDestination(item: $selectedMovie) { movie in
                MovieDetailView(movie: movie)
            }
        }
    }
}

struct FeaturedHeroCard: View {
    let movie: Movie
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottomLeading) {
                AsyncImage(url: URL(string: movie.posterURL)) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    default:
                        Rectangle()
                            .fill(Color(.systemGray6))
                            .overlay(Image(systemName: "film").font(.largeTitle).foregroundColor(.gray))
                    }
                }
                .frame(height: 240)
                .frame(maxWidth: .infinity)
                .clipped()

                LinearGradient(
                    colors: [.clear, .black.opacity(0.85)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text("FEATURED")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.red)
                        .clipShape(Capsule())

                    Text(movie.title)
                        .font(.title2.weight(.bold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    HStack(spacing: 8) {
                        Text(movie.category)
                        Text("•")
                        Text(String(movie.year))
                        Text("•")
                        Text(movie.duration)
                    }
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.85))
                }
                .padding()
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct MovieGridCard: View {
    let movie: Movie

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            AsyncImage(url: URL(string: movie.posterURL)) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                default:
                    Rectangle()
                        .fill(Color(.systemGray6))
                        .overlay(
                            Image(systemName: "play.rectangle.fill")
                                .font(.title)
                                .foregroundColor(.gray)
                        )
                }
            }
            .frame(height: 210)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            Text(movie.title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.white)
                .lineLimit(1)

            HStack {
                Text(movie.category)
                Spacer()
                Label("\(movie.views)", systemImage: "eye")
            }
            .font(.caption2)
            .foregroundColor(.secondary)
        }
    }
}
