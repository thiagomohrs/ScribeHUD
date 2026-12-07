import Foundation

enum WaystoneInspector {

    private static let waystoneIdentifiers: [String] = [
        "item class: waystones",
        "classe do item: pedras de caminho",
        "clase de objeto: piedras de camino",
        "gegenstandsklasse: wegsteine",
        "waystone tier:"
    ]

    private static let headerPatterns: [String] = [
        "item class:",
        "classe do item:",
        "clase de objeto:",
        "gegenstandsklasse:",
        "rarity:",
        "raridade:",
        "waystone tier:"
    ]

    static func isWaystone(_ text: String) -> Bool {
        let lines = text.components(separatedBy: .newlines)
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let lowercased = trimmed.lowercased()
            for identifier in waystoneIdentifiers {
                if lowercased.contains(identifier) {
                    return true
                }
            }
        }
        return false
    }

    static func evaluateWaystone(text: String, rules: WaystoneRules = .defaultRules) -> WaystoneEvaluationResult? {
        guard isWaystone(text) else { return nil }

        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var tier = 1
        var rarity = "Normal"
        var name: String?
        var isCorrupted = false
        var itemRarityBonus = 0
        var packSizeBonus = 0
        var waystoneDropBonus = 0
        var modLines: [String] = []

        for line in lines {
            let lowercased = line.lowercased()

            // Check if this is a header/separator line
            if isHeaderOrSeparator(line) {
                // Parse tier from "Waystone Tier: N"
                if let tierValue = parseTier(from: line) {
                    tier = tierValue
                }
                // Parse rarity
                if lowercased.hasPrefix("rarity:") || lowercased.hasPrefix("raridade:") {
                    let colonIndex = line.firstIndex(of: ":")
                    if let colonIndex = colonIndex, line.index(after: colonIndex) < line.endIndex {
                        let value = line[line.index(after: colonIndex)...].trimmingCharacters(in: .whitespaces)
                        if !value.isEmpty {
                            rarity = value
                        }
                    }
                }
                continue
            }

            // Check corrupted
            if lowercased == "corrupted" || lowercased == "corrompido" {
                isCorrupted = true
                continue
            }

            // Parse name: first non-header line
            if name == nil {
                // Check if tier is embedded in name like "(Tier 5)"
                if let tierFromName = parseTierFromName(line) {
                    tier = tierFromName
                }
                name = line
                continue
            }

            // This is a mod/stat line
            modLines.append(line)

            // Parse item rarity bonus
            if let value = parseItemRarityBonus(from: line) {
                itemRarityBonus += value
            }

            // Parse pack size bonus
            if let value = parsePackSizeBonus(from: line) {
                packSizeBonus += value
            }

            // Parse waystone drop bonus
            if let value = parseWaystoneDropBonus(from: line) {
                waystoneDropBonus += value
            }
        }

        // Build avoidMatches
        let avoidModsLowercased = rules.avoidMods.map { $0.lowercased() }
        var avoidMatches: [String] = []
        for line in modLines {
            let lowercased = line.lowercased()
            for mod in avoidModsLowercased {
                if lowercased.contains(mod) {
                    if !avoidMatches.contains(line) {
                        avoidMatches.append(line)
                    }
                    break
                }
            }
        }

        // Build seekMatches
        let seekModsLowercased = rules.seekMods.map { $0.lowercased() }
        var seekMatches: [String] = []
        for line in modLines {
            let lowercased = line.lowercased()
            for mod in seekModsLowercased {
                if lowercased.contains(mod) {
                    if !seekMatches.contains(line) {
                        seekMatches.append(line)
                    }
                    break
                }
            }
        }

        // Determine risk level
        let dangerIndicators = ["reflect", "cannot leech", "no regeneration", "minus maximum"]
        let hasDangerIndicator = avoidMatches.contains { match in
            let lowercased = match.lowercased()
            return dangerIndicators.contains { lowercased.contains($0) }
        }

        let riskLevel: WaystoneRiskLevel
        if avoidMatches.count >= 2 || hasDangerIndicator {
            riskLevel = .dangerous
        } else if avoidMatches.count == 1 || (isCorrupted && tier >= 10) {
            riskLevel = .caution
        } else {
            riskLevel = .safe
        }

        return WaystoneEvaluationResult(
            name: name ?? "Unknown",
            tier: tier,
            rarity: rarity,
            isCorrupted: isCorrupted,
            itemRarityBonus: itemRarityBonus > 0 ? itemRarityBonus : nil,
            packSizeBonus: packSizeBonus > 0 ? packSizeBonus : nil,
            waystoneDropBonus: waystoneDropBonus > 0 ? waystoneDropBonus : nil,
            avoidMatches: avoidMatches,
            seekMatches: seekMatches,
            riskLevel: riskLevel
        )
    }

    // MARK: - Private Helpers

    private static func isHeaderOrSeparator(_ line: String) -> Bool {
        let lowercased = line.lowercased()
        if line.hasPrefix("----") {
            return true
        }
        for pattern in headerPatterns {
            if lowercased.hasPrefix(pattern) {
                return true
            }
        }
        return false
    }

    private static func parseTier(from line: String) -> Int? {
        let lowercased = line.lowercased()
        guard lowercased.hasPrefix("waystone tier:") else { return nil }
        let valuePart = line.dropFirst("waystone tier:".count).trimmingCharacters(in: .whitespaces)
        return Int(valuePart)
    }

    private static func parseTierFromName(_ line: String) -> Int? {
        guard let openParen = line.firstIndex(of: "("),
              let closeParen = line.firstIndex(of: ")"),
              openParen < closeParen else { return nil }
        let inner = line[line.index(after: openParen)..<closeParen]
        let innerString = String(inner).trimmingCharacters(in: .whitespaces)
        let lowercased = innerString.lowercased()
        guard lowercased.hasPrefix("tier ") else { return nil }
        let numberPart = innerString.dropFirst("tier ".count).trimmingCharacters(in: .whitespaces)
        return Int(numberPart)
    }

    private static func parseItemRarityBonus(from line: String) -> Int? {
        let lowercased = line.lowercased()

        // Pattern: "Item Rarity: +X%"
        if lowercased.contains("item rarity:") {
            if let plusIndex = line.firstIndex(of: "+") {
                let afterPlus = line[line.index(after: plusIndex)...]
                let numberPart = afterPlus.prefix { $0.isNumber || $0 == "." }
                if let value = Int(numberPart) {
                    return value
                }
            }
        }

        // Pattern: "X% increased Rarity of Items"
        if lowercased.contains("increased rarity of items") {
            let numberPart = line.prefix { $0.isNumber || $0 == "." }
            if let value = Int(numberPart) {
                return value
            }
        }

        return nil
    }

    private static func parsePackSizeBonus(from line: String) -> Int? {
        let lowercased = line.lowercased()

        // Pattern: "Monster Pack Size: +X%"
        if lowercased.contains("monster pack size:") {
            if let plusIndex = line.firstIndex(of: "+") {
                let afterPlus = line[line.index(after: plusIndex)...]
                let numberPart = afterPlus.prefix { $0.isNumber || $0 == "." }
                if let value = Int(numberPart) {
                    return value
                }
            }
        }

        // Pattern: "X% increased Pack Size"
        if lowercased.contains("increased pack size") {
            let numberPart = line.prefix { $0.isNumber || $0 == "." }
            if let value = Int(numberPart) {
                return value
            }
        }

        return nil
    }

    private static func parseWaystoneDropBonus(from line: String) -> Int? {
        let lowercased = line.lowercased()

        // Pattern: "Waystone Drop Chance: +X%"
        if lowercased.contains("waystone drop chance:") {
            if let plusIndex = line.firstIndex(of: "+") {
                let afterPlus = line[line.index(after: plusIndex)...]
                let numberPart = afterPlus.prefix { $0.isNumber || $0 == "." }
                if let value = Int(numberPart) {
                    return value
                }
            }
        }

        return nil
    }
}
