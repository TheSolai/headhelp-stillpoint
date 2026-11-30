import Foundation

/// Fetches a free library resource from its publisher.
///
/// The only hosts used are the World Health Organization's own IRIS repository and — for the
/// bundled texts — the app bundle. Nothing is proxied, cached on a third-party server, or
/// fetched from anywhere the user did not ask for.
public enum FreeLibraryDownloader {

    public enum DownloadError: LocalizedError {
        case badResponse(Int)
        case emptyFile
        case notAPDF

        public var errorDescription: String? {
            switch self {
            case .badResponse(let code): return "The server returned HTTP \(code)."
            case .emptyFile: return "The downloaded file was empty."
            case .notAPDF: return "The downloaded file was not a readable PDF."
            }
        }
    }

    /// Downloads a file and returns a local file URL.
    ///
    /// - Parameters:
    ///   - url: where to fetch it from.
    ///   - fileName: the name to save it under, which is also what the indexer will title it.
    public static func download(_ url: URL, fileName: String) async throws -> URL {
        var request = URLRequest(url: url)
        request.timeoutInterval = 180
        request.setValue("Stillpoint/1.0", forHTTPHeaderField: "User-Agent")

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw error
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw DownloadError.badResponse(http.statusCode)
        }
        guard data.count > 0 else { throw DownloadError.emptyFile }

        // Sanity-check the payload so a stray HTML error page is not indexed as a book.
        let looksLikePDF = data.count > 4 && data.prefix(4) == Data("%PDF".utf8)
        if !looksLikePDF {
            throw DownloadError.notAPDF
        }

        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("stillpoint-free-library", isDirectory: true)
            .appendingPathComponent(fileName)
        try FileManager.default.createDirectory(
            at: destination.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: destination, options: .atomic)
        return destination
    }
}
