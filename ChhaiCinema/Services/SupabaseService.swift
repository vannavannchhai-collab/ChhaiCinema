import Foundation

enum SupabaseError: LocalizedError {
    case invalidURL
    case notConfigured
    case serverError(String)
    case decodingError

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid Supabase URL."
        case .notConfigured:
            return "Please set your Supabase URL and Anon Key in Config.swift."
        case .serverError(let msg):
            return msg
        case .decodingError:
            return "Failed to parse server response."
        }
    }
}

@MainActor
final class MovieStore: ObservableObject {
    @Published var movies: [Movie] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isAdminUnlocked = false

    private var isConfigured: Bool {
        !AppConfig.supabaseURL.contains("YOUR_PROJECT_ID") &&
        !AppConfig.supabaseAnonKey.contains("YOUR_SUPABASE_ANON_KEY")
    }

    func fetchMovies() async {
        guard isConfigured else {
            self.errorMessage = SupabaseError.notConfigured.localizedDescription
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        guard let url = URL(string: "\(AppConfig.supabaseURL)/rest/v1/movies?select=*&order=created_at.desc") else {
            errorMessage = SupabaseError.invalidURL.localizedDescription
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(AppConfig.supabaseAnonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(AppConfig.supabaseAnonKey)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let text = String(data: data, encoding: .utf8) ?? "Unknown error"
                throw SupabaseError.serverError(text)
            }
            let decoded = try JSONDecoder().decode([Movie].self, from: data)
            self.movies = decoded
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func uploadFile(data: Data, bucket: String, fileName: String, contentType: String) async throws -> String {
        guard isConfigured else { throw SupabaseError.notConfigured }

        let safeName = fileName.replacingOccurrences(of: " ", with: "_")
        guard let url = URL(string: "\(AppConfig.supabaseURL)/storage/v1/object/\(bucket)/\(safeName)") else {
            throw SupabaseError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(AppConfig.supabaseAnonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(AppConfig.supabaseAnonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        request.setValue("true", forHTTPHeaderField: "x-upsert")
        request.httpBody = data

        let (respData, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let text = String(data: respData, encoding: .utf8) ?? "Upload failed"
            throw SupabaseError.serverError(text)
        }

        return "\(AppConfig.supabaseURL)/storage/v1/object/public/\(bucket)/\(safeName)"
    }

    func createMovie(_ payload: NewMoviePayload) async throws {
        guard isConfigured else { throw SupabaseError.notConfigured }
        guard let url = URL(string: "\(AppConfig.supabaseURL)/rest/v1/movies") else {
            throw SupabaseError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(AppConfig.supabaseAnonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(AppConfig.supabaseAnonKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("return=representation", forHTTPHeaderField: "Prefer")
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? "Failed to save movie"
            throw SupabaseError.serverError(text)
        }

        await fetchMovies()
    }

    func deleteMovie(_ movie: Movie) async throws {
        guard isConfigured else { throw SupabaseError.notConfigured }
        guard let url = URL(string: "\(AppConfig.supabaseURL)/rest/v1/movies?id=eq.\(movie.id.uuidString)") else {
            throw SupabaseError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue(AppConfig.supabaseAnonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(AppConfig.supabaseAnonKey)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? "Failed to delete movie"
            throw SupabaseError.serverError(text)
        }

        movies.removeAll { $0.id == movie.id }
    }

    func incrementViews(for movie: Movie) async {
        guard isConfigured else { return }
        guard let url = URL(string: "\(AppConfig.supabaseURL)/rest/v1/movies?id=eq.\(movie.id.uuidString)") else {
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue(AppConfig.supabaseAnonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(AppConfig.supabaseAnonKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body = ["views": movie.views + 1]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        _ = try? await URLSession.shared.data(for: request)

        if let idx = movies.firstIndex(where: { $0.id == movie.id }) {
            movies[idx].views += 1
        }
    }
}
