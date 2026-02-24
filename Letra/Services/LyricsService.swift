import Foundation

/// Fetches time-synced lyrics from the LRCLIB public API.
///
/// LRCLIB (https://lrclib.net) is a free, community-driven lyrics database
/// that provides synced lyrics in LRC format with no API key required.
actor LyricsService {

    private let session: URLSession
    private let baseURL = "https://lrclib.net/api"

    /// Simple in-memory cache keyed by "artist - title".
    private var cache: [String: [LyricLine]] = [:]

    init(session: URLSession = .shared) {
        self.session = session
    }

    /// Fetch synced lyrics for a given track.
    /// Returns an empty array if no synced lyrics are found.
    func fetchLyrics(title: String, artist: String, album: String = "", duration: TimeInterval = 0) async -> [LyricLine] {
        let cacheKey = "\(artist.lowercased()) - \(title.lowercased())"
        if let cached = cache[cacheKey] {
            return cached
        }

        guard !title.isEmpty, !artist.isEmpty else { return [] }

        // Try the precise "get" endpoint first, then fall back to search
        if let lines = await fetchFromGetEndpoint(title: title, artist: artist, album: album, duration: duration), !lines.isEmpty {
            cache[cacheKey] = lines
            return lines
        }

        if let lines = await fetchFromSearchEndpoint(title: title, artist: artist), !lines.isEmpty {
            cache[cacheKey] = lines
            return lines
        }

        return []
    }

    /// Clear the cache (e.g. on memory warning).
    func clearCache() {
        cache.removeAll()
    }

    // MARK: - Private

    private func fetchFromGetEndpoint(title: String, artist: String, album: String, duration: TimeInterval) async -> [LyricLine]? {
        var components = URLComponents(string: "\(baseURL)/get")
        var queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist),
        ]
        if !album.isEmpty {
            queryItems.append(URLQueryItem(name: "album_name", value: album))
        }
        if duration > 0 {
            queryItems.append(URLQueryItem(name: "duration", value: String(Int(duration))))
        }
        components?.queryItems = queryItems

        guard let url = components?.url else { return nil }

        do {
            var request = URLRequest(url: url)
            request.setValue("Letra iOS App (https://github.com/jezzlucena/letra)", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                return nil
            }

            let result = try JSONDecoder().decode(LRCLIBResponse.self, from: data)
            if let synced = result.syncedLyrics, !synced.isEmpty {
                return LRCParser.parse(synced)
            }
            return nil
        } catch {
            return nil
        }
    }

    private func fetchFromSearchEndpoint(title: String, artist: String) async -> [LyricLine]? {
        var components = URLComponents(string: "\(baseURL)/search")
        components?.queryItems = [
            URLQueryItem(name: "q", value: "\(artist) \(title)"),
        ]

        guard let url = components?.url else { return nil }

        do {
            var request = URLRequest(url: url)
            request.setValue("Letra iOS App (https://github.com/jezzlucena/letra)", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                return nil
            }

            let results = try JSONDecoder().decode([LRCLIBResponse].self, from: data)

            // Find the best match that has synced lyrics
            let match = results.first { result in
                result.syncedLyrics != nil &&
                result.artistName.localizedCaseInsensitiveCompare(artist) == .orderedSame &&
                result.trackName.localizedCaseInsensitiveCompare(title) == .orderedSame
            } ?? results.first { $0.syncedLyrics != nil }

            if let synced = match?.syncedLyrics {
                return LRCParser.parse(synced)
            }
            return nil
        } catch {
            return nil
        }
    }
}

// MARK: - LRCLIB API Response

private struct LRCLIBResponse: Decodable {
    let trackName: String
    let artistName: String
    let albumName: String?
    let duration: Double?
    let syncedLyrics: String?
    let plainLyrics: String?
}
