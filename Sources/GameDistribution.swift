import Foundation
import CryptoKit

struct GameDistribution: Decodable {
    struct Entry: Decodable {
        let path: String
        let size: Int64
        let md5: String
        let url: URL
    }

    struct Folder: Decodable { let path: String }
    let files: [Entry]
    let directories: [Folder]
    let size: Int64
    static let endpoint = URL(string: "https://api.loadingbay.com/app/v1/file_distribution/download_app?app_id=40&version=1")!

    // Same main_content as StageGame.py, serialized with compact JSON and unescaped slashes.
    static func verified(_ data: Data) throws -> GameDistribution {
        guard let envelope = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let payload = envelope["data"] as? [String: Any],
              let package = payload["main_content"] as? [String: Any] else {
            throw Problem("Loading Bay did not return a game distribution.")
        }
        let canonical = try JSONSerialization.data(withJSONObject: package, options: [.sortedKeys, .withoutEscapingSlashes])
        let digest = SHA256.hash(data: canonical).map { String(format: "%02x", $0) }.joined()
        guard digest == "b36dc6909d293eb7e02d577a9fb5ac3ba483b19e6dcba4ff4539a026f3259da8",
              package["startup_path"] as? String == "dwrg.exe" else {
            throw Problem("The official release changed. Update IdentityV.app before downloading.")
        }
        let result = try JSONDecoder().decode(Self.self, from: canonical)
        try result.validate()
        return result
    }

    func validate() throws {
        let paths = directories.map(\.path) + files.map(\.path)
        guard !files.isEmpty, files.reduce(Int64(0), { $0 + $1.size }) == size,
              Set(paths.map { $0.lowercased() }).count == paths.count,
              paths.allSatisfy({ path in
                  !path.contains("\\") && !path.contains(":") &&
                  path.components(separatedBy: "/").allSatisfy { !["", ".", ".."].contains($0) }
              }),
              files.allSatisfy({ $0.size > 0 && $0.url.absoluteString.hasPrefix("https://h55na-h.gdl.easebar.com/") }) else {
            throw Problem("Unexpected paths, file sizes or server in the game distribution.")
        }
    }
}

// Only accept direct HTTPS responses from the two official endpoints.
final class GameTransfer: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }

    private let session = URLSession(configuration: .ephemeral)

    func manifest() async throws -> GameDistribution {
        let request = URLRequest(url: GameDistribution.endpoint, timeoutInterval: 45)
        let (data, response) = try await session.data(for: request, delegate: self)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw Problem("Could not retrieve the official file list. Try again later.")
        }
        return try GameDistribution.verified(data)
    }

    func chunk(_ entry: GameDistribution.Entry, _ range: Range<Int64>) async throws -> Data {
        var request = URLRequest(url: entry.url, timeoutInterval: 60)
        let span = "\(range.lowerBound)-\(range.upperBound - 1)"
        request.setValue("bytes=" + span, forHTTPHeaderField: "Range")
        request.setValue("identity", forHTTPHeaderField: "Accept-Encoding")
        for attempt in 0...3 {
            try Task.checkCancellation()
            do {
                let (data, result) = try await session.data(for: request, delegate: self)
                guard let http = result as? HTTPURLResponse, data.count == range.count,
                      (http.statusCode == 206 && http.value(forHTTPHeaderField: "Content-Range") == "bytes \(span)/\(entry.size)") ||
                      (http.statusCode == 200 && range == 0..<entry.size) else {
                    throw Problem("Unexpected response for \(entry.path). Retry to resume.")
                }
                return data
            } catch {
                if attempt == 3 { throw error }
                try await Task.sleep(for: .seconds(1 << attempt))
            }
        }
        throw Problem("Download interrupted.")
    }
}
