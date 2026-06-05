import Foundation

struct OGMetadata: Sendable {
    let title: String?
    let imageURL: URL?
    let description: String?
    let siteName: String?
}

struct URLResolverService {

    // MARK: - Public API

    func resolve(_ urlString: String) async throws -> OGMetadata {
        guard let url = URL(string: urlString) else {
            throw URLResolverError.invalidURL
        }

        var request = URLRequest(url: url)
        // Present as mobile Safari so sites return proper OG tags
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
            + "AppleWebKit/605.1.15 (KHTML, like Gecko) "
            + "Version/17.0 Mobile/15E148 Safari/604.1",
            forHTTPHeaderField: "User-Agent"
        )
        request.timeoutInterval = 10

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode) else {
            throw URLResolverError.httpError
        }

        guard let html = String(data: data, encoding: .utf8)
                      ?? String(data: data, encoding: .isoLatin1) else {
            throw URLResolverError.encodingError
        }

        return parseOGTags(from: html, baseURL: url)
    }

    // MARK: - OG tag parsing (internal for testability)

    func parseOGTags(from html: String, baseURL: URL) -> OGMetadata {
        OGMetadata(
            title: extract(property: "og:title", from: html),
            imageURL: resolveImageURL(extract(property: "og:image", from: html), base: baseURL),
            description: extract(property: "og:description", from: html),
            siteName: extract(property: "og:site_name", from: html)
        )
    }

    // MARK: - Private helpers

    /// Extract a meta tag value. Handles both attribute orderings and single/double quotes.
    private func extract(property: String, from html: String) -> String? {
        // Two patterns: property first or content first
        let patterns = [
            #"<meta[^>]+property=["']\#(NSRegularExpression.escapedPattern(for: property))["'][^>]+content=["']([^"']+)["']"#,
            #"<meta[^>]+content=["']([^"']+)["'][^>]+property=["']\#(NSRegularExpression.escapedPattern(for: property))["']"#
        ]

        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { continue }
            let nsHTML = html as NSString
            let range = NSRange(location: 0, length: nsHTML.length)
            guard let match = regex.firstMatch(in: html, options: [], range: range),
                  match.numberOfRanges > 1 else { continue }
            let captureRange = match.range(at: 1)
            guard captureRange.location != NSNotFound else { continue }
            let raw = nsHTML.substring(with: captureRange)
            return decode(htmlEntities: raw).trimmingCharacters(in: .whitespaces)
        }
        return nil
    }

    private func resolveImageURL(_ raw: String?, base: URL) -> URL? {
        guard let raw, !raw.isEmpty else { return nil }
        if raw.hasPrefix("http://") || raw.hasPrefix("https://") {
            return URL(string: raw)
        }
        if raw.hasPrefix("/") {
            var components = URLComponents(url: base, resolvingAgainstBaseURL: false)
            components?.path = raw
            components?.query = nil
            return components?.url
        }
        return nil
    }

    private func decode(htmlEntities string: String) -> String {
        string
            .replacingOccurrences(of: "&amp;",  with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;",  with: "'")
            .replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&lt;",   with: "<")
            .replacingOccurrences(of: "&gt;",   with: ">")
    }

    // MARK: - Errors

    enum URLResolverError: LocalizedError {
        case invalidURL, httpError, encodingError

        var errorDescription: String? {
            switch self {
            case .invalidURL:     return "That doesn't look like a valid URL."
            case .httpError:      return "Couldn't load that page."
            case .encodingError:  return "Couldn't read the page content."
            }
        }
    }
}
