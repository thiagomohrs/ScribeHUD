import Foundation

// MARK: - GameVersionCompatibility

enum GameVersionCompatibility {
    static let currentGameVersion = "1.0"
    static let selectableVersions = ["0.4", "0.5", "1.0", "1.1"]

    static func normalize(_ raw: String) -> String {
        let cleaned = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "v", with: "")
            .replacingOccurrences(of: ".*", with: "")
        let parts = cleaned.split(separator: ".")
        if parts.count >= 2 { return "\(parts[0]).\(parts[1])" }
        return cleaned
    }

    static func isCompatible(
        supportedVersions: [String]?,
        legacyGameVersion: String?,
        with targetVersion: String
    ) -> Bool {
        let targetNorm = normalize(targetVersion)
        let targetRaw = targetVersion.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        if let list = supportedVersions?.filter({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }),
           !list.isEmpty {
            return list.contains { entry in
                let raw = entry.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if raw == "*" || raw == "all" || raw == targetRaw { return true }
                return normalize(raw) == targetNorm
            }
        }
        if let legacy = legacyGameVersion, !legacy.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return normalize(legacy) == targetNorm
        }
        return true
    }

    static func badgeText(supportedVersions: [String]?, legacyGameVersion: String?) -> String? {
        if let list = supportedVersions?.filter({ !$0.isEmpty }), !list.isEmpty {
            let unique = Array(NSOrderedSet(array: list.map { normalize($0) })) as? [String] ?? list
            return unique.map { "v\($0)" }.joined(separator: ", ")
        }
        if let legacy = legacyGameVersion, !legacy.isEmpty {
            return "v\(normalize(legacy))"
        }
        return nil
    }
}

// MARK: - BossPrepProfile

struct BossPrepProfile: Codable, Equatable, Sendable {
    var damageTypes: [String]
    var resistantTo: [String]
    var weakTo: [String]
    var recommendedSwaps: [String]

    enum CodingKeys: String, CodingKey {
        case damageTypes = "damage_types"
        case resistantTo = "resistant_to"
        case weakTo = "weak_to"
        case recommendedSwaps = "recommended_swaps"
    }
}

// MARK: - LayoutMarker

struct LayoutMarker: Codable, Identifiable, Equatable, Sendable {
    var x: Double
    var y: Double
    var label: String
    var type: String

    var id: String { "\(type)_\(label)_\(x)_\(y)" }
}

// MARK: - WaystoneRules

struct WaystoneRules: Codable, Equatable, Sendable {
    var avoidMods: [String]
    var seekMods: [String]

    enum CodingKeys: String, CodingKey {
        case avoidMods = "avoid_mods"
        case seekMods = "seek_mods"
    }

    static let defaultRules = WaystoneRules(
        avoidMods: [
            "cannot leech",
            "no regeneration",
            "less recovery rate",
            "reflect",
            "steal charges",
            "elemental weakness",
            "minus maximum player resistances",
            "penetrates"
        ],
        seekMods: [
            "increased item rarity",
            "monster pack size",
            "rare monsters",
            "magic monsters",
            "waystones found"
        ]
    )
}

// MARK: - WaystoneRiskLevel

enum WaystoneRiskLevel: String, Codable, Equatable, Sendable {
    case safe
    case caution
    case dangerous

    var displayName: String {
        switch self {
        case .safe: return "Seguro"
        case .caution: return "Atenção"
        case .dangerous: return "Perigoso"
        }
    }
}

// MARK: - WaystoneEvaluationResult

struct WaystoneEvaluationResult: Equatable, Sendable {
    let name: String
    let tier: Int
    let rarity: String
    let isCorrupted: Bool
    let itemRarityBonus: Int?
    let packSizeBonus: Int?
    let waystoneDropBonus: Int?
    let avoidMatches: [String]
    let seekMatches: [String]
    let riskLevel: WaystoneRiskLevel
}

// MARK: - PermanentReward

struct PermanentReward: Codable, Identifiable, Equatable, Sendable {
    let id: String
    let act: Int
    let zoneName: String
    let bossOrQuest: String
    let rewardType: String
    let rewardValue: String
    let howToGet: String
    let triggerId: String

    enum CodingKeys: String, CodingKey {
        case id
        case act
        case zoneName = "zone_name"
        case bossOrQuest = "boss_or_quest"
        case rewardType = "reward_type"
        case rewardValue = "reward_value"
        case howToGet = "how_to_get"
        case triggerId = "trigger_id"
    }
}

// MARK: - PermanentRewardFilter

enum PermanentRewardFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "Todas"
    case shouldHave = "Deveria ter pego"
    case upcoming = "Ainda vou pegar"

    var id: String { rawValue }
}

// MARK: - PermanentRewardsLoader

enum PermanentRewardsLoader {

    static func loadBundledRewards() -> [PermanentReward] {
        let fileName = "permanent_rewards_1_0"
        let fileExtension = "json"

        if let url = Bundle.module.url(forResource: fileName, withExtension: fileExtension),
           let data = try? Data(contentsOf: url),
           let rewards = try? JSONDecoder().decode([PermanentReward].self, from: data) {
            return rewards
        }

        if let url = Bundle.main.url(forResource: fileName, withExtension: fileExtension),
           let data = try? Data(contentsOf: url),
           let rewards = try? JSONDecoder().decode([PermanentReward].self, from: data) {
            return rewards
        }

        return []
    }

    static func filter(
        _ rewards: [PermanentReward],
        completedIds: Set<String>,
        currentAct: Int,
        filter: PermanentRewardFilter,
        search: String
    ) -> [PermanentReward] {
        let trimmedSearch = search.trimmingCharacters(in: .whitespacesAndNewlines)

        let result: [PermanentReward]
        switch filter {
        case .shouldHave:
            result = rewards.filter { !completedIds.contains($0.id) && $0.act <= currentAct }
        case .upcoming:
            result = rewards.filter { !completedIds.contains($0.id) && $0.act > currentAct }
        case .all:
            result = rewards
        }

        guard !trimmedSearch.isEmpty else { return result }

        let lowercasedSearch = trimmedSearch.lowercased()
        return result.filter { reward in
            reward.zoneName.lowercased().contains(lowercasedSearch)
                || reward.bossOrQuest.lowercased().contains(lowercasedSearch)
                || reward.rewardValue.lowercased().contains(lowercasedSearch)
                || reward.howToGet.lowercased().contains(lowercasedSearch)
        }
    }
}
