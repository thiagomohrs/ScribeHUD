import AppKit
import Foundation

// MARK: - ParsedItem

struct ParsedItem: Equatable, Sendable {
    let itemClass: String
    let rarity: String
    let name: String
    let itemLevel: Int?
    let rawLines: [String]
}

// MARK: - ItemInspector

final class ItemInspector {
    var onItemEvaluated: ((ItemEvaluationResult, ParsedItem) -> Void)?
    var onWaystoneEvaluated: ((WaystoneEvaluationResult) -> Void)?
    var onNoItemFound: (() -> Void)?
    var weightsProvider: (() -> [String: [String: Double]])?
    var waystoneRulesProvider: (() -> WaystoneRules?)?

    init() {}

    // MARK: - Manual Single-Shot Inspection (GGG ToS Compliant: 1 read per manual key press)

    @discardableResult
    func inspectClipboardOnce() -> Bool {
        guard let text = NSPasteboard.general.string(forType: .string) else {
            onNoItemFound?()
            return false
        }

        if let waystone = WaystoneInspector.evaluateWaystone(text: text, rules: waystoneRulesProvider?() ?? .defaultRules) {
            onWaystoneEvaluated?(waystone)
            return true
        }

        guard let item = Self.parseClipboardText(text),
              let weights = weightsProvider?() else {
            onNoItemFound?()
            return false
        }

        let result = Self.evaluate(item: item, weights: weights)
        onItemEvaluated?(result, item)
        return true
    }

    // MARK: - Static Pure Methods

    /// Parses raw clipboard text into a `ParsedItem` if it looks like a PoE 2 item.
    static func parseClipboardText(_ text: String) -> ParsedItem? {
        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        let classPrefixes = [
            "Item Class:", "Classe do Item:", "Clase de objeto:", "Gegenstandsklasse:",
            "Classe d'objet:", "Класс предмета:", "아이템 종류:", "アイテムクラス:", "物品类别:", "ประเภทไอเทม:"
        ]
        let rarityPrefixes = [
            "Rarity:", "Raridade:", "Rareza:", "Seltenheit:", "Rareté:",
            "Редкость:", "희귀도:", "レア度:", "稀 有 度:", "稀有度:", "ความหายาก:"
        ]

        guard let (classLine, matchedClassPrefix) = lines.compactMap({ line -> (String, String)? in
            guard let p = classPrefixes.first(where: { line.hasPrefix($0) }) else { return nil }
            return (line, p)
        }).first else {
            return nil
        }

        let rawClass = classLine
            .replacingOccurrences(of: matchedClassPrefix, with: "")
            .trimmingCharacters(in: .whitespaces)

        let rarity = lines.compactMap({ line -> String? in
            guard let p = rarityPrefixes.first(where: { line.hasPrefix($0) }) else { return nil }
            return line.replacingOccurrences(of: p, with: "").trimmingCharacters(in: .whitespaces)
        }).first ?? "Normal"

        let name = lines
            .first { line in
                !classPrefixes.contains(where: { line.hasPrefix($0) }) &&
                !rarityPrefixes.contains(where: { line.hasPrefix($0) }) &&
                !line.hasPrefix("+") &&
                !line.hasPrefix("Sockets:")
            }
            ?? "Unknown"

        let itemLevelPrefixes = ["Item Level:", "Nível do Item:", "Nivel de objeto:", "Gegenstandsstufe:", "Niveau de l'objet:"]
        let itemLevel: Int? = lines.compactMap { line in
            guard let p = itemLevelPrefixes.first(where: { line.hasPrefix($0) }) else { return nil }
            let digits = line.replacingOccurrences(of: p, with: "").trimmingCharacters(in: .whitespaces)
            return Int(digits.components(separatedBy: CharacterSet.decimalDigits.inverted).joined())
        }.first

        let itemClass = normalizeItemClass(rawClass)

        return ParsedItem(
            itemClass: itemClass,
            rarity: rarity,
            name: name,
            itemLevel: itemLevel,
            rawLines: lines
        )
    }

    /// Maps plural PoE 2 item class names to their singular form used in build weights.
    static func normalizeItemClass(_ rawClass: String) -> String {
        let mapping: [String: String] = [
            "Sceptres": "Sceptre", "Cetros": "Sceptre", "Szepter": "Sceptre", "Скипетры": "Sceptre", "셉터": "Sceptre", "セプター": "Sceptre", "短杖": "Sceptre",
            "Helmets": "Helmet", "Capacetes": "Helmet", "Cascos": "Helmet", "Helme": "Helmet", "Casques": "Helmet", "Шлемы": "Helmet", "투구": "Helmet", "兜": "Helmet", "头部装备": "Helmet",
            "Body Armours": "Body Armour", "Peitorais": "Body Armour", "Armaduras": "Body Armour", "Körperrüstungen": "Body Armour", "Armures": "Body Armour", "Нательная броня": "Body Armour", "갑옷": "Body Armour", "鎧": "Body Armour", "胸甲": "Body Armour",
            "Boots": "Boots", "Botas": "Boots", "Stiefel": "Boots", "Bottes": "Boots", "Сапоги": "Boots", "장화": "Boots", "靴": "Boots", "鞋子": "Boots",
            "Amulets": "Amulet", "Amuletos": "Amulet", "Amulette": "Amulet", "Amulettes": "Amulet", "Амулеты": "Amulet", "목걸이": "Amulet", "アミュレット": "Amulet", "项链": "Amulet",
            "Rings": "Ring", "Anéis": "Ring", "Anillos": "Ring", "Ringe": "Ring", "Bagues": "Ring", "Кольца": "Ring", "반지": "Ring", "指輪": "Ring", "戒指": "Ring",
            "Shields": "Shield", "Escudos": "Shield", "Schilde": "Shield", "Boucliers": "Shield", "Щиты": "Shield", "방패": "Shield", "盾": "Shield", "盾牌": "Shield",
            "Foci": "Focus", "Focos": "Focus", "Fokusse": "Focus", "Focaliseurs": "Focus", "Фокусы": "Focus", "집중구": "Focus", "フォーカス": "Focus", "法器": "Focus",
            "Gloves": "Gloves", "Luvas": "Gloves", "Guantes": "Gloves", "Handschuhe": "Gloves", "Gants": "Gloves", "Перчатки": "Gloves", "장갑": "Gloves", "手袋": "Gloves", "手套": "Gloves",
            "Belts": "Belt", "Cintos": "Belt", "Cinturones": "Belt", "Gürtel": "Belt", "Ceintures": "Belt", "Пояса": "Belt", "허리띠": "Belt", "ベルト": "Belt", "腰带": "Belt"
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
