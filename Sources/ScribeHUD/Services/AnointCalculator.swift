import Foundation

// MARK: - DistilledEmotion

enum DistilledEmotion: String, CaseIterable, Identifiable, Codable, Sendable {
    case ire = "Ire"
    case guilt = "Guilt"
    case greed = "Greed"
    case paranoia = "Paranoia"
    case envy = "Envy"
    case disgust = "Disgust"
    case despair = "Despair"
    case fear = "Fear"
    case suffering = "Suffering"
    case isolation = "Isolation"

    var id: String { rawValue }

    var tierRank: Int {
        Self.allCases.firstIndex(of: self)! + 1
    }
}

// MARK: - AnointRecipe

struct AnointRecipe: Codable, Identifiable, Equatable, Sendable {
    let id: String
    let notable: String
    let emotions: [String]
    let effect: String
    let tags: [String]
}

// MARK: - AnointCalculator

enum AnointCalculator {

    // MARK: Loading

    static func loadBundledRecipes() -> [AnointRecipe] {
        let fileName = "anoints_1_0"
        let decoder = JSONDecoder()

        if let url = Bundle.module.url(forResource: fileName, withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let recipes = try? decoder.decode([AnointRecipe].self, from: data) {
            return recipes
        }

        if let url = Bundle.main.url(forResource: fileName, withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let recipes = try? decoder.decode([AnointRecipe].self, from: data) {
            return recipes
        }

        return []
    }

    // MARK: Search

    static func search(
        recipes: [AnointRecipe],
        query: String,
        buildKeywords: [String] = [],
        onlyBuildRelevant: Bool = false
    ) -> [AnointRecipe] {
        let normalizedQuery = query.lowercased()
        let normalizedKeywords = buildKeywords.map { $0.lowercased() }

        func isBuildRelevant(_ recipe: AnointRecipe) -> Bool {
            guard !normalizedKeywords.isEmpty else { return false }
            let tagsLower = recipe.tags.map { $0.lowercased() }
            let effectLower = recipe.effect.lowercased()
            return normalizedKeywords.contains { keyword in
                tagsLower.contains { $0.contains(keyword) } || effectLower.contains(keyword)
            }
        }

        var results = recipes

        if onlyBuildRelevant {
            results = results.filter { isBuildRelevant($0) }
        }

        if !normalizedQuery.isEmpty {
            results = results.filter { recipe in
                let notableMatch = recipe.notable.lowercased().contains(normalizedQuery)
                let effectMatch = recipe.effect.lowercased().contains(normalizedQuery)
                let tagsMatch = recipe.tags.contains { $0.lowercased().contains(normalizedQuery) }
                let emotionsMatch = recipe.emotions.contains { $0.lowercased().contains(normalizedQuery) }
                return notableMatch || effectMatch || tagsMatch || emotionsMatch
            }
        }

        return results.sorted { a, b in
            let aRelevant = isBuildRelevant(a)
            let bRelevant = isBuildRelevant(b)
            if aRelevant != bRelevant {
                return aRelevant
            }
            return false
        }
    }

    // MARK: Crafting

    static func canCraft(_ recipe: AnointRecipe, inventory: [String: Int]) -> Bool {
        let normalizedInventory = Dictionary(inventory.map { ($0.key.lowercased(), $0.value) }, uniquingKeysWith: +)
        let requiredCounts = Dictionary(grouping: recipe.emotions.map { $0.lowercased() }, by: { $0 })
            .mapValues { $0.count }

        for (emotion, requiredCount) in requiredCounts {
            let available = normalizedInventory[emotion, default: 0]
            if available < requiredCount {
                return false
            }
        }

        return true
    }

    // MARK: Craftable

    static func craftableRecipes(from recipes: [AnointRecipe], inventory: [String: Int]) -> [AnointRecipe] {
        let craftable = recipes.filter { canCraft($0, inventory: inventory) }

        return craftable.sorted { a, b in
            let maxTierA = a.emotions.map { emotionTierRank($0) }.max() ?? 0
            let maxTierB = b.emotions.map { emotionTierRank($0) }.max() ?? 0
            return maxTierA > maxTierB
        }
    }

    // MARK: Private Helpers

    private static func emotionTierRank(_ emotion: String) -> Int {
        let lower = emotion.lowercased()
        return DistilledEmotion.allCases.first { $0.rawValue.lowercased() == lower }?.tierRank ?? 0
    }
}
