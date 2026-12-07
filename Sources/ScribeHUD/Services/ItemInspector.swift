import AppKit
import Foundation

// MARK: - ParsedItem

struct ParsedItem: Equatable, Sendable {
    let itemClass: String
    let rarity: String
    let name: String
    let rawLines: [String]
}

// MARK: - ItemInspector

final class ItemInspector {
    var onItemEvaluated: ((ItemEvaluationResult) -> Void)?
    var onNoItemFound: (() -> Void)?
    var weightsProvider: (() -> [String: [String: Double]])?

    init() {}

    // MARK: - Manual Single-Shot Inspection (GGG ToS Compliant: 1 read per manual key press)

    @discardableResult
    func inspectClipboardOnce() -> Bool {
        guard let text = NSPasteboard.general.string(forType: .string),
              let item = Self.parseClipboardText(text),
              let weights = weightsProvider?() else {
            onNoItemFound?()
            return false
        }

        let result = Self.evaluate(item: item, weights: weights)
        onItemEvaluated?(result)
        return true
    }

    // MARK: - Static Pure Methods

    /// Parses raw clipboard text into a `ParsedItem` if it looks like a PoE 2 item.
    static func parseClipboardText(_ text: String) -> ParsedItem? {
        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        guard let classLine = lines.first(where: { $0.hasPrefix("Item Class:") }) else {
            return nil
        }

        let rawClass = classLine
            .replacingOccurrences(of: "Item Class:", with: "")
            .trimmingCharacters(in: .whitespaces)

        let rarity = lines
            .first(where: { $0.hasPrefix("Rarity:") })
            .map { $0.replacingOccurrences(of: "Rarity:", with: "").trimmingCharacters(in: .whitespaces) }
            ?? "Normal"

        let name = lines
            .first { line in
                !line.hasPrefix("Item Class:") &&
                !line.hasPrefix("Rarity:") &&
                !line.hasPrefix("+") &&
                !line.hasPrefix("Sockets:")
            }
            ?? "Unknown"

        let itemClass = normalizeItemClass(rawClass)

        return ParsedItem(
            itemClass: itemClass,
            rarity: rarity,
            name: name,
            rawLines: lines
        )
    }

    /// Maps plural PoE 2 item class names to their singular form used in build weights.
    static func normalizeItemClass(_ rawClass: String) -> String {
        let mapping: [String: String] = [
            "Sceptres": "Sceptre",
            "Helmets": "Helmet",
            "Body Armours": "Body Armour",
            "Boots": "Boots",
            "Amulets": "Amulet",
            "Rings": "Ring",
            "Shields": "Shield",
            "Foci": "Focus",
            "Gloves": "Gloves",
            "Belts": "Belt"
        ]
        return mapping[rawClass] ?? rawClass
    }

    /// Evaluates a parsed item against build weights and returns a scored result.
    static func evaluate(item: ParsedItem, weights: [String: [String: Double]]) -> ItemEvaluationResult {
        var merged: [String: Double] = [:]

        if let global = weights["Global"] {
            for (stat, w) in global { merged[stat] = w }
        }
        if let slot = weights[item.itemClass] {
            for (stat, w) in slot { merged[stat] = w }
        }

        let statPatterns: [String: [String]] = [
            "+Level of all Minion Skills": ["level of all minion skills", "level of all spell skills"],
            "Spirit": ["to spirit", "increased spirit"],
            "Movement Speed": ["increased movement speed"],
            "Maximum Life": ["to maximum life", "increased maximum life"],
            "Energy Shield": ["to maximum energy shield", "increased energy shield"],
            "Resistances": ["fire resistance", "cold resistance", "lightning resistance", "chaos resistance", "all elemental resistances"],
            "Minion Damage": ["minion damage", "minions deal"],
            "Minion Attack and Cast Speed": ["minion attack and cast speed", "minions have"],
            "Minion Life": ["minion life", "minions have increased maximum life"],
            "Allies in your Presence": ["allies in your presence"]
        ]

        var score: Double = 0
        var matchedStats: [MatchedStat] = []

        for line in item.rawLines {
            let lower = line.lowercased()
            if lower.hasPrefix("item class:") || lower.hasPrefix("rarity:") || lower.hasPrefix("requirements:") || lower == "--------" {
                continue
            }
            for (statName, weight) in merged {
                let patterns = statPatterns[statName] ?? [statName.lowercased()]
                if patterns.contains(where: { lower.contains($0) }) {
                    score += weight
                    matchedStats.append(MatchedStat(statName: statName, rawLine: line, weight: weight))
                    break
                }
            }
        }

        let isUpgrade = score >= 8.0
        let grade: String
        switch score {
        case 14...:
            grade = "Upgrade Excelente"
        case 8..<14:
            grade = "Bom Upgrade"
        case 4..<8:
            grade = "Situacional"
        default:
            grade = "Ignorar"
        }

        return ItemEvaluationResult(
            itemName: item.name,
            itemClass: item.itemClass,
            rarity: item.rarity,
            score: score,
            isUpgrade: isUpgrade,
            grade: grade,
            matchedStats: matchedStats
        )
    }
}
