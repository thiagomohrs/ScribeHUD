import Foundation

enum TradeLinkGenerator {

    static let defaultLeague = "Conquerors of Wraeclast"

    static let supportedSlots: [(slot: String, label: String, tradeCategory: String)] = [
        ("Sceptre",      "Cetro",    "weapon.sceptre"),
        ("Helmet",       "Capacete", "armour.helmet"),
        ("Body Armour",  "Peitoral", "armour.chest"),
        ("Gloves",       "Luvas",    "armour.gloves"),
        ("Boots",        "Botas",    "armour.boots"),
        ("Amulet",       "Amuleto",  "accessory.amulet"),
        ("Ring",         "Anel",     "accessory.ring"),
        ("Belt",         "Cinto",    "accessory.belt"),
    ]

    // MARK: - URL Construction

    static func buildSearchURL(
        slot: String,
        playerLevel: Int,
        buildWeights: [String: [String: Double]],
        league: String = defaultLeague
    ) -> URL? {
        guard let slotInfo = supportedSlots.first(where: { $0.slot == slot }) else {
            return nil
        }

        let topStats = prioritizedStats(for: slot, from: buildWeights)

        var query: [String: Any] = [
            "status": ["option": "online"],
            "filters": [
                "type_filters": [
                    "filters": [
                        "category": ["option": slotInfo.tradeCategory]
                    ]
                ],
                "req_filters": [
                    "filters": [
                        "lvl": ["max": max(1, playerLevel)]
                    ]
                ]
            ]
        ]

        if !topStats.isEmpty {
            query["stats"] = topStats.map { stat in
                ["id": stat, "type": 5, "value": 0]
            }
        }

        guard
            let jsonData = try? JSONSerialization.data(
                withJSONObject: query,
                options: [.sortedKeys]
            ),
            let jsonString = String(data: jsonData, encoding: .utf8)
        else {
            return nil
        }

        let encodedLeague = league
            .addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? league

        let encodedJSON = jsonString
            .addingPercentEncoding(withAllowedCharacters: Self.queryValueAllowed) ?? jsonString

        let urlString = "https://www.pathofexile.com/trade2/search/poe2/\(encodedLeague)?q=\(encodedJSON)"
        return URL(string: urlString)
    }

    // MARK: - Helpers

    private static let queryValueAllowed: CharacterSet = {
        var set = CharacterSet.alphanumerics
        set.insert(charactersIn: "-._~")
        return set
    }()

    private static func prioritizedStats(
        for slot: String,
        from buildWeights: [String: [String: Double]]
    ) -> [String] {
        let weights = buildWeights[slot] ?? buildWeights["Global"] ?? [:]
        return weights
            .sorted { $0.value > $1.value }
            .prefix(3)
            .map(\.key)
    }
}
