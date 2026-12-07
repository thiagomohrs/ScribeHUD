import Foundation

// MARK: - UpdateInfo

struct UpdateInfo: Equatable, Sendable {
    let latestVersion: String
    let currentVersion: String
    let releaseNotes: String
    let downloadURL: URL
    let isUpdateAvailable: Bool
}

// MARK: - UpdateChecker

enum UpdateChecker {

    static let latestReleaseEndpoint = URL(
        string: "https://api.github.com/repos/thiagomohrs/ScribeHUD/releases/latest"
    )!

    // MARK: Current Version

    static func currentAppVersion() -> String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    // MARK: Version Comparison

    static func isNewerVersion(_ candidate: String, than current: String) -> Bool {
        let candidateParts = parseVersion(candidate)
        let currentParts = parseVersion(current)

        let count = max(candidateParts.count, currentParts.count)

        for i in 0..<count {
            let c = i < candidateParts.count ? candidateParts[i] : 0
            let cur = i < currentParts.count ? currentParts[i] : 0
            if c != cur { return c > cur }
        }
        return false
    }

    private static func parseVersion(_ version: String) -> [Int] {
        let stripped = version.hasPrefix("v") ? String(version.dropFirst()) : version
        return stripped
            .split(separator: ".")
            .compactMap { Int($0) }
    }

    // MARK: Check Latest Release

    static func checkLatestRelease() async throws -> UpdateInfo {
        let (data, response) = try await URLSession.shared.data(from: latestReleaseEndpoint)

        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            throw UpdateError.badResponse
        }

        let release = try JSONDecoder().decode(GitHubRelease.self, from: data)

        let latestVersion = release.tagName
        let currentVersion = currentAppVersion()

        let downloadURL: URL
        if let dmgAsset = release.assets.first(where: {
            $0.browserDownloadURL.absoluteString.hasSuffix(".dmg")
        }) {
            downloadURL = dmgAsset.browserDownloadURL
        } else {
            downloadURL = release.htmlURL
        }

        return UpdateInfo(
            latestVersion: latestVersion,
            currentVersion: currentVersion,
            releaseNotes: release.body,
            downloadURL: downloadURL,
            isUpdateAvailable: isNewerVersion(latestVersion, than: currentVersion)
        )
    }
}

// MARK: - GitHub API Models

private struct GitHubRelease: Decodable {
    let tagName: String
    let body: String
    let htmlURL: URL
    let assets: [Asset]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case body
        case htmlURL = "html_url"
        case assets
    }

    struct Asset: Decodable {
        let browserDownloadURL: URL

        enum CodingKeys: String, CodingKey {
            case browserDownloadURL = "browser_download_url"
        }
    }
}

// MARK: - Errors

enum UpdateError: LocalizedError {
    case badResponse

    var errorDescription: String? {
        switch self {
        case .badResponse:
            return "Received an unexpected response from the update server."
        }
    }
}
