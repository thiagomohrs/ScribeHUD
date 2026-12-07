import Foundation
import Compression

// MARK: - Errors

enum BuildImporterError: LocalizedError, Sendable {
    case invalidBase64
    case decompressionFailed
    case xmlParseFailed(String)
    case urlFetchFailed(String)
    case unsupportedPlatform
    case noContentFound

    var errorDescription: String? {
        switch self {
        case .invalidBase64: return "Invalid Base64 encoding in build code."
        case .decompressionFailed: return "Failed to decompress build data."
        case .xmlParseFailed(let detail): return "XML parse error: \(detail)"
        case .urlFetchFailed(let detail): return "URL fetch failed: \(detail)"
        case .unsupportedPlatform: return "Unsupported platform."
        case .noContentFound: return "No recognizable build content found."
        }
    }
}

// MARK: - BuildImporter

enum BuildImporter {

    // MARK: PoB2 Code & pobb.in Import

    /// Normalizes a `pobb.in/<id>` or `https://pobb.in/<id>` link to `https://pobb.in/<id>/raw`.
    static func normalizePobbInURL(_ rawInput: String) -> URL? {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains("\n") else { return nil }
        let normalizedString: String
        if trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://") {
            normalizedString = trimmed
        } else if trimmed.lowercased().hasPrefix("pobb.in/") {
            normalizedString = "https://\(trimmed)"
        } else {
            return nil
        }
        guard var components = URLComponents(string: normalizedString),
              let host = components.host?.lowercased(),
              host == "pobb.in" || host == "www.pobb.in" else {
            return nil
        }
        var path = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !path.isEmpty else { return nil }
        if !path.lowercased().hasSuffix("/raw") {
            path += "/raw"
        }
        components.scheme = "https"
        components.host = "pobb.in"
        components.path = "/\(path)"
        components.query = nil
        components.fragment = nil
        return components.url
    }

    static func importFromPoBOrPobbIn(_ rawInput: String) async throws -> BuildProfile {
        if let rawURL = normalizePobbInURL(rawInput) {
            var request = URLRequest(url: rawURL)
            request.setValue("ScribeHUD/1.0", forHTTPHeaderField: "User-Agent")
            let data: Data
            do {
                (data, _) = try await URLSession.shared.data(for: request)
            } catch {
                throw BuildImporterError.urlFetchFailed(error.localizedDescription)
            }
            guard let code = String(data: data, encoding: .utf8), !code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw BuildImporterError.urlFetchFailed("Resposta vazia de pobb.in")
            }
            var profile = try importFromPoBCode(code)
            let originalLink = rawURL.absoluteString.replacingOccurrences(of: "/raw", with: "")
            profile.source = BuildSource(platform: "pob2", externalURL: originalLink, rawImportCode: code.trimmingCharacters(in: .whitespacesAndNewlines))
            return profile
        }
        return try importFromPoBCode(rawInput)
    }

    static func importFromPoBCode(_ rawCode: String) throws -> BuildProfile {
        let trimmed = rawCode.trimmingCharacters(in: .whitespacesAndNewlines)
        let base64 = try decodeBase64(trimmed)

        let xmlData = try decompressZlib(base64)
        guard let xmlString = String(data: xmlData, encoding: .utf8) ?? String(data: xmlData, encoding: .isoLatin1) else {
            throw BuildImporterError.xmlParseFailed("Encoding failure")
        }

        let delegate = PoBXMLParserDelegate()
        let parser = XMLParser(data: Data(xmlString.utf8))
        parser.delegate = delegate
        guard parser.parse() else {
            throw BuildImporterError.xmlParseFailed(parser.parserError?.localizedDescription ?? "Unknown")
        }

        let charClass = delegate.parsedClassName ?? "Witch"
        let asc = delegate.ascendancyName
        let title = delegate.buildName ?? ([charClass, asc].compactMap { $0 }.joined(separator: " ") + " (PoB2)")
        let slug = title.lowercased().replacingOccurrences(of: "[^a-z0-9]+", with: "_", options: .regularExpression)
        let gemMilestone = GemProgressionStep(
            level: delegate.buildLevel ?? 1,
            title: "Gemas Importadas (PoB2)",
            gems: delegate.extractedGems,
            ascendancyNote: asc.map { "Ascendência: \($0)" },
            tips: ["Gemas extraídas automaticamente do código Path of Building 2."]
        )

        return BuildProfile(
            buildId: "pob2_\(slug)",
            title: title,
            author: "PoB2 Import",
            gameVersion: "1.0.0",
            source: BuildSource(platform: "pob2", externalURL: nil, rawImportCode: trimmed),
            characterClass: charClass,
            ascendancy: asc,
            vendorRegex: "movement|spirit|resistance",
            buildWeights: ["Global": delegate.buildWeights],
            gemProgression: delegate.extractedGems.isEmpty ? [] : [gemMilestone],
            situationalOverrides: [:]
        )
    }

    // MARK: Web URL Import

    static func importFromWebURL(_ urlString: String) async throws -> BuildProfile {
        guard let url = URL(string: urlString) else {
            throw BuildImporterError.urlFetchFailed("Invalid URL: \(urlString)")
        }
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36", forHTTPHeaderField: "User-Agent")
        let data: Data
        do {
            (data, _) = try await URLSession.shared.data(for: request)
        } catch {
            throw BuildImporterError.urlFetchFailed(error.localizedDescription)
        }
        let html = String(data: data, encoding: .utf8) ?? ""
        return parseWebHTML(html, url: url)
    }

    static func parseWebHTML(_ html: String, url: URL) -> BuildProfile {
        let host = (url.host() ?? "").lowercased()
        let platform: String
        if host.contains("maxroll") { platform = "maxroll" }
        else if host.contains("mobalytics") { platform = "mobalytics" }
        else { platform = "web" }

        let title = extractTitle(from: html) ?? "Imported Web Build"
        let (className, ascendancy) = detectClassAndAscendancy(from: html)
        let gemNames = detectKnownGems(in: html)
        let slug = title.lowercased().replacingOccurrences(of: "[^a-z0-9]+", with: "_", options: .regularExpression)

        let globalWeights: [String: Double] = [
            "Movement Speed": 8.0, "Maximum Life": 5.0, "Energy Shield": 4.0, "Resistances": 4.0, "Spirit": 6.0
        ]
        let steps: [GemProgressionStep] = gemNames.isEmpty ? [] : [
            GemProgressionStep(level: 1, title: "Gemas Detectadas do Guia Web", gems: gemNames, ascendancyNote: ascendancy.map { "Ascendência: \($0)" }, tips: ["Rascunho gerado a partir de \(url.host() ?? "web")."])
        ]

        return BuildProfile(
            buildId: "\(platform)_\(slug)",
            title: title,
            author: platform.capitalized,
            gameVersion: "1.0.0",
            source: BuildSource(platform: platform, externalURL: url.absoluteString, rawImportCode: nil),
            characterClass: className ?? "Witch",
            ascendancy: ascendancy,
            vendorRegex: "movement|spirit|resistance",
            buildWeights: ["Global": globalWeights],
            gemProgression: steps,
            situationalOverrides: [:]
        )
    }

    // MARK: - Private Helpers

    private static func decodeBase64(_ raw: String) throws -> Data {
        var corrected = raw.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while corrected.count % 4 != 0 { corrected.append("=") }
        guard let data = Data(base64Encoded: corrected), !data.isEmpty else {
            throw BuildImporterError.invalidBase64
        }
        return data
    }

    private static func decompressZlib(_ data: Data) throws -> Data {
        let maxOutput = 8 * 1024 * 1024
        var output = [UInt8](repeating: 0, count: maxOutput)

        // Try stripping 2-byte zlib header (0x78 xx)
        if data.count > 2, data[data.startIndex] == 0x78 {
            let payload = data.subdata(in: data.index(data.startIndex, offsetBy: 2)..<data.endIndex)
            let result = try? rawDecompress(payload, into: &output, capacity: maxOutput)
            if let result { return result }
        }

        // Fallback: try raw deflate directly
        let result = try? rawDecompress(data, into: &output, capacity: maxOutput)
        guard let result else { throw BuildImporterError.decompressionFailed }
        return result
    }

    private static func rawDecompress(_ input: Data, into output: inout [UInt8], capacity: Int) throws -> Data {
        let srcLen = input.count
        let destLen = capacity
        var src = [UInt8](input)
        var written = 0

        let status = compression_decode_buffer(
            &output, destLen,
            &src, srcLen,
            nil,
            COMPRESSION_ZLIB
        )
        guard status > 0 else {
            throw BuildImporterError.decompressionFailed
        }
        written = status
        return Data(output[0..<written])
    }

    private static func extractTitle(from html: String) -> String? {
        guard let start = html.range(of: "<title", options: .caseInsensitive),
              let openEnd = html[html.index(after: start.lowerBound)...].range(of: ">"),
              let close = html[html.index(after: openEnd.upperBound)...].range(of: "</title", options: .caseInsensitive)
        else { return nil }
        var title = String(html[html.index(after: openEnd.upperBound)..<close.lowerBound])
        title = title
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return title.isEmpty ? nil : title
    }

    private static func detectClassAndAscendancy(from html: String) -> (String?, String?) {
        let lower = html.lowercased()
        let classes = ["Witch", "Sorceress", "Ranger", "Monk", "Mercenary", "Warrior", "Huntress"]
        let ascendancies = ["Infernalist", "Blood Mage", "Stormweaver", "Chronomancer", "Deadeye", "Pathfinder", "Invoker", "Acolyte of Chayula", "Witchhunter", "Gemling Legionnaire", "Titan", "Warbringer", "Amazon", "Ritualist"]
        let className = classes.first { lower.contains($0.lowercased()) }
        let ascName = ascendancies.first { lower.contains($0.lowercased()) }
        return (className, ascName)
    }

    private static let knownGemNames: [String] = [
        "Skeletal Arsonists", "Skeletal Warriors", "Skeletal Clerics", "Skeletal Brute",
        "Raging Spirits", "Flame Wall", "Flammability", "Pain Offering", "Bind Spectre",
        "Muster", "Crazed Minions", "Feeding Frenzy", "Spark", "Archmage",
        "Lightning Arrow", "Gas Arrow", "Tempest Flurry", "Ice Strike",
        "Hammer of the Gods", "Detonate Dead", "Contagion", "Unearth"
    ]

    private static func detectKnownGems(in html: String) -> [String] {
        let lower = html.lowercased()
        return knownGemNames.filter { lower.contains($0.lowercased()) }
    }
}

// MARK: - PoB2 XML Parser Delegate

private final class PoBXMLParserDelegate: NSObject, XMLParserDelegate {
    var buildName: String?
    var parsedClassName: String?
    var ascendancyName: String?
    var buildLevel: Int?
    var extractedGems: [String] = []
    var buildWeights: [String: Double] = [:]

    private var currentElement = ""
    private var currentSkillName: String?
    private var currentItemText = ""
    private var inItem = false

    private let modifierKeys: [(pattern: String, weight: Double)] = [
        ("Level of all Minion Skills", 0.95),
        ("Level of all Spell Skills", 0.90),
        ("Spirit", 0.70),
        ("Movement Speed", 0.60),
        ("Maximum Life", 0.55),
        ("Energy Shield", 0.50),
        ("Fire Resistance", 0.35),
        ("Cold Resistance", 0.35),
        ("Lightning Resistance", 0.35),
        ("Physical Damage", 0.65),
        ("Spell Damage", 0.80),
        ("Minion Damage", 0.85),
        ("Attack Speed", 0.50),
        ("Cast Speed", 0.60)
    ]

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String]) {
        currentElement = name
        if name == "Build" {
            parsedClassName = attributeDict["className"]
            ascendancyName = attributeDict["ascendClassName"]
            buildLevel = attributeDict["level"].flatMap { Int($0) }
        }
        if name == "Skill" {
            currentSkillName = attributeDict["name"]
        }
        if name == "Gem" {
            let gemName = attributeDict["nameSpec"] ?? attributeDict["name"] ?? ""
            if !gemName.isEmpty && !extractedGems.contains(gemName) {
                extractedGems.append(gemName)
            }
        }
        if name == "Item" {
            inItem = true
            currentItemText = ""
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inItem {
            currentItemText += string
        }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName qName: String?) {
        if name == "Item" {
            inItem = false
            for (pattern, weight) in modifierKeys {
                if currentItemText.contains(pattern) {
                    buildWeights[pattern, default: 0] = max(buildWeights[pattern, default: 0], weight)
                }
            }
            currentItemText = ""
        }
        if name == "Skill" {
            currentSkillName = nil
        }
        currentElement = ""
    }
}
