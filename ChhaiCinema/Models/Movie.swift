import Foundation

struct Movie: Identifiable, Codable, Hashable {
    let id: UUID
    let title: String
    let description: String
    let category: String
    let year: Int
    let duration: String
    let posterURL: String
    let videoURL: String
    var views: Int
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case description
        case category
        case year
        case duration
        case posterURL = "poster_url"
        case videoURL = "video_url"
        case views
        case createdAt = "created_at"
    }
}

struct NewMoviePayload: Codable {
    let title: String
    let description: String
    let category: String
    let year: Int
    let duration: String
    let posterURL: String
    let videoURL: String

    enum CodingKeys: String, CodingKey {
        case title
        case description
        case category
        case year
        case duration
        case posterURL = "poster_url"
        case videoURL = "video_url"
    }
}

enum MovieCategory: String, CaseIterable, Identifiable {
    case all = "All"
    case khmer = "Khmer"
    case action = "Action"
    case romance = "Romance"
    case comedy = "Comedy"
    case horror = "Horror"
    case drama = "Drama"
    case anime = "Anime"

    var id: String { rawValue }
}
