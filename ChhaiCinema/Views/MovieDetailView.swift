import SwiftUI

struct MovieDetailView: View {
    @EnvironmentObject var store: MovieStore
    @Environment(\.dismiss) private var dismiss
    let movie: Movie

    @State private var showPlayer = false
    @State private var showDeleteConfirm = false
    @State private var isDeleting = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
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
                .frame(height: 300)
                .frame(maxWidth: .infinity)
                .clipped()

                VStack(alignment: .leading, spacing: 12) {
                    Text(movie.title)
                        .font(.title.weight(.bold))
                        .foregroundColor(.white)

                    HStack(spacing: 12) {
                        Text(movie.category)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.red.opacity(0.2))
                            .foregroundColor(.red)
                            .clipShape(Capsule())

                        Text(String(movie.year))
                        Text("•")
                        Text(movie.duration)
                        Text("•")
                        Label("\(movie.views) views", systemImage: "eye")
                    }
                    .font(.caption.weight(.medium))
                    .foregroundColor(.secondary)

                    Button {
                        showPlayer = true
                        Task {
                            await store.incrementViews(for: movie)
                        }
                    } label: {
                        Label("Watch Now", systemImage: "play.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .padding(.top, 4)

                    Text("Synopsis")
                        .font(.headline)
                        .padding(.top, 6)

                    Text(movie.description.isEmpty ? "No description available." : movie.description)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .lineSpacing(4)

                    if store.isAdminUnlocked {
                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Label(isDeleting ? "Deleting..." : "Delete Movie (Admin)", systemImage: "trash")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.bordered)
                        .disabled(isDeleting)
                        .padding(.top, 16)
                    }
                }
                .padding(.horizontal)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showPlayer) {
            if let url = URL(string: movie.videoURL) {
                PlayerView(videoURL: url, title: movie.title)
            }
        }
        .confirmationDialog("Delete this movie?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                isDeleting = true
                Task {
                    try? await store.deleteMovie(movie)
                    isDeleting = false
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}
