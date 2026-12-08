import Foundation

// MARK: - Enums

enum GuideCategory: String, Codable, CaseIterable, Sendable {
    case campaign, bosses, atlas, craft, league

    var displayName: String { displayName(in: .ptBR) }

    func displayName(in lang: AppLanguage) -> String {
        switch self {
        case .campaign: L10n.t(.catCampaign, lang)
        case .bosses: L10n.t(.catBosses, lang)
        case .atlas: L10n.t(.catAtlas, lang)
        case .craft: L10n.t(.catCraft, lang)
        case .league: L10n.t(.catLeague, lang)
        }
    }
}

enum TriggerType: String, Codable, CaseIterable, Sendable {
    case levelUp = "level_up"
    case zoneEnter = "zone_enter"
    case bossEncounter = "boss_encounter"
    case screenOCR = "screen_ocr"
    case leagueEvent = "league_event"
    case itemEval = "item_eval"

    var displayName: String { displayName(in: .ptBR) }

    func displayName(in lang: AppLanguage) -> String {
        switch self {
        case .levelUp: L10n.t(.trigLevelUp, lang)
        case .zoneEnter: L10n.t(.trigZone, lang)
        case .bossEncounter: L10n.t(.trigBoss, lang)
        case .screenOCR: L10n.t(.trigOCR, lang)
        case .leagueEvent: L10n.t(.trigLeague, lang)
        case .itemEval: L10n.t(.trigItem, lang)
        }
    }
}

// MARK: - Build Models

struct BuildSource: Codable, Equatable, Sendable {
    var platform: String
    var externalURL: String?
    var rawImportCode: String?

    enum CodingKeys: String, CodingKey {
        case platform
        case externalURL = "external_url"
        case rawImportCode = "raw_import_code"
    }
}

struct GemProgressionStep: Codable, Identifiable, Equatable, Sendable {
    var level: Int
    var title: String
    var gems: [String]
    var ascendancyNote: String?
    var tips: [String]

    var id: String { "lvl_\(level)_\(title)" }

    enum CodingKeys: String, CodingKey {
        case level, title, gems, tips
        case ascendancyNote = "ascendancy_note"
    }
}

struct LevelRegexRule: Codable, Equatable, Sendable {
    var minLevel: Int
    var maxLevel: Int
    var regex: String

    enum CodingKeys: String, CodingKey {
        case minLevel = "min_level"
        case maxLevel = "max_level"
        case regex
    }
}

struct BuildProfile: Codable, Identifiable, Equatable, Sendable {
    var schemaType: String
    var buildId: String
    var title: String
    var author: String?
    var gameVersion: String?
    var supportedGameVersions: [String]?
    var source: BuildSource?
    var characterClass: String
    var ascendancy: String?
    var vendorRegex: String?
    var dynamicVendorRegex: [LevelRegexRule]?
    var waystoneRules: WaystoneRules?
    var buildWeights: [String: [String: Double]]
    var gemProgression: [GemProgressionStep]
    var situationalOverrides: [String: [String]]

    var id: String { buildId }

    enum CodingKeys: String, CodingKey {
        case schemaType = "schema_type"
        case buildId = "build_id"
        case title, author
        case gameVersion = "game_version"
        case supportedGameVersions = "supported_game_versions"
        case source
        case characterClass = "class"
        case ascendancy
        case vendorRegex = "vendor_regex"
        case dynamicVendorRegex = "dynamic_vendor_regex"
        case waystoneRules = "waystone_rules"
        case buildWeights = "build_weights"
        case gemProgression = "gem_progression"
        case situationalOverrides = "situational_overrides"
    }

    init(
        schemaType: String = "build",
        buildId: String,
        title: String,
        author: String? = nil,
        gameVersion: String? = nil,
        supportedGameVersions: [String]? = nil,
        source: BuildSource? = nil,
        characterClass: String,
        ascendancy: String? = nil,
        vendorRegex: String? = nil,
        dynamicVendorRegex: [LevelRegexRule]? = nil,
        waystoneRules: WaystoneRules? = nil,
        buildWeights: [String: [String: Double]] = [:],
        gemProgression: [GemProgressionStep] = [],
        situationalOverrides: [String: [String]] = [:]
    ) {
        self.schemaType = schemaType
        self.buildId = buildId
        self.title = title
        self.author = author
        self.gameVersion = gameVersion
        self.supportedGameVersions = supportedGameVersions
        self.source = source
        self.characterClass = characterClass
        self.ascendancy = ascendancy
        self.vendorRegex = vendorRegex
        self.dynamicVendorRegex = dynamicVendorRegex
        self.waystoneRules = waystoneRules
        self.buildWeights = buildWeights
        self.gemProgression = gemProgression
        self.situationalOverrides = situationalOverrides
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaType = try c.decodeIfPresent(String.self, forKey: .schemaType) ?? "build"
        buildId = try c.decode(String.self, forKey: .buildId)
        title = try c.decode(String.self, forKey: .title)
        author = try c.decodeIfPresent(String.self, forKey: .author)
        gameVersion = try c.decodeIfPresent(String.self, forKey: .gameVersion)
        supportedGameVersions = try c.decodeIfPresent([String].self, forKey: .supportedGameVersions)
        source = try c.decodeIfPresent(BuildSource.self, forKey: .source)
        characterClass = try c.decode(String.self, forKey: .characterClass)
        ascendancy = try c.decodeIfPresent(String.self, forKey: .ascendancy)
        vendorRegex = try c.decodeIfPresent(String.self, forKey: .vendorRegex)
        dynamicVendorRegex = try c.decodeIfPresent([LevelRegexRule].self, forKey: .dynamicVendorRegex)
        waystoneRules = try c.decodeIfPresent(WaystoneRules.self, forKey: .waystoneRules)
        gemProgression = try c.decodeIfPresent([GemProgressionStep].self, forKey: .gemProgression) ?? []
        situationalOverrides = try c.decodeIfPresent([String: [String]].self, forKey: .situationalOverrides) ?? [:]

        if let raw = try c.decodeIfPresent([String: [String: Double]].self, forKey: .buildWeights) {
            buildWeights = Self.normalizeWeights(raw)
        } else if let raw = try c.decodeIfPresent([String: [String]].self, forKey: .buildWeights) {
            buildWeights = Self.normalizeWeights(Self.arrayToWeights(raw))
        } else {
            buildWeights = [:]
        }
    }

    private static let slotNormalization: [String: String] = [
        "body_armour": "Body Armour", "body": "Body Armour",
        "sceptre": "Sceptre", "staff": "Sceptre",
        "gloves": "Gloves", "glove": "Gloves",
        "boots": "Boots", "boot": "Boots",
        "helm": "Helm", "helmet": "Helm",
        "shield": "Shield", "quiver": "Quiver",
        "ring": "Ring", "amulet": "Amulet",
        "belt": "Belt", "weapon": "Weapon"
    ]

    private static func normalizeWeights(_ raw: [String: [String: Double]]) -> [String: [String: Double]] {
        var result: [String: [String: Double]] = [:]
        for (slot, gems) in raw {
            let normalizedSlot = slotNormalization[slot.lowercased()] ?? slot
            var filteredGems: [String: Double] = [:]
            for (gem, weight) in gems where !gem.hasPrefix("_") {
                filteredGems[gem] = weight
            }
            if !filteredGems.isEmpty {
                result[normalizedSlot] = filteredGems
            }
        }
        return result
    }

    private static func arrayToWeights(_ raw: [String: [String]]) -> [String: [String: Double]] {
        var result: [String: [String: Double]] = [:]
        for (slot, gems) in raw {
            var weighted: [String: Double] = [:]
            for (i, gem) in gems.enumerated() {
                let weight = max(10 - Double(i) * 2, 2)
                weighted[gem] = weight
            }
            result[slot] = weighted
        }
        return result
    }
    func resolvedVendorRegex(forLevel level: Int) -> String? {
        if let rules = dynamicVendorRegex,
           let match = rules.first(where: { level >= $0.minLevel && level <= $0.maxLevel }) {
            return match.regex
        }
        return vendorRegex
    }

    func resolvedVendorRegexInfo(forLevel level: Int) -> (regex: String, rangeLabel: String?)? {
        if let rules = dynamicVendorRegex,
           let match = rules.first(where: { level >= $0.minLevel && level <= $0.maxLevel }) {
            return (match.regex, "Lv. \(match.minLevel)–\(match.maxLevel)")
        }
        if let fallback = vendorRegex, !fallback.isEmpty {
            return (fallback, nil)
        }
        return nil
    }

    func isCompatible(with version: String) -> Bool {
        GameVersionCompatibility.isCompatible(supportedVersions: supportedGameVersions, legacyGameVersion: gameVersion, with: version)
    }

    var versionBadge: String? {
        GameVersionCompatibility.badgeText(supportedVersions: supportedGameVersions, legacyGameVersion: gameVersion)
    }
}

// MARK: - Guide Models

struct NavigationHint: Codable, Equatable, Sendable {
    var direction: String
    var landmarkTell: String
    var priority: String?
    var layoutPattern: String?
    var layoutMarkers: [LayoutMarker]?

    enum CodingKeys: String, CodingKey {
        case direction
        case landmarkTell = "landmark_tell"
        case priority
        case layoutPattern = "layout_pattern"
        case layoutMarkers = "layout_markers"
    }
}

struct TriggerCondition: Codable, Equatable, Sendable {
    var level: Int?
    var zoneContains: String?
    var textContains: String?

    enum CodingKeys: String, CodingKey {
        case level
        case zoneContains = "zone_contains"
        case textContains = "text_contains"
    }
}

struct GuideTrigger: Codable, Identifiable, Equatable, Sendable {
    var id: String
    var type: TriggerType
    var level: Int?
    var zonePattern: String?
    var bossName: String?
    var ocrKeywords: [String]?
    var itemClass: String?
    var title: String
    var summary: String?
    var tips: [String]?
    var priority: Int?
    var vendorRegex: String?
    var coopTip: String?
    var contextTags: [String]
    var navigation: NavigationHint?
    var preBossZones: [String]?
    var bossPrep: BossPrepProfile?

    enum CodingKeys: String, CodingKey {
        case id, type, level, title, summary, tips, priority, navigation
        case zonePattern = "zone_pattern"
        case bossName = "boss_name"
        case ocrKeywords = "ocr_keywords"
        case itemClass = "item_class"
        case vendorRegex = "vendor_regex"
        case coopTip = "coop_tip"
        case contextTags = "context_tags"
        case preBossZones = "pre_boss_zones"
        case bossPrep = "boss_prep"
        case condition
    }

    init(
        id: String,
        type: TriggerType,
        level: Int? = nil,
        zonePattern: String? = nil,
        bossName: String? = nil,
        ocrKeywords: [String]? = nil,
        itemClass: String? = nil,
        title: String,
        summary: String? = nil,
        tips: [String]? = nil,
        priority: Int? = nil,
        vendorRegex: String? = nil,
        coopTip: String? = nil,
        contextTags: [String] = [],
        navigation: NavigationHint? = nil,
        preBossZones: [String]? = nil,
        bossPrep: BossPrepProfile? = nil
    ) {
        self.id = id
        self.type = type
        self.level = level
        self.zonePattern = zonePattern
        self.bossName = bossName
        self.ocrKeywords = ocrKeywords
        self.itemClass = itemClass
        self.title = title
        self.summary = summary
        self.tips = tips
        self.priority = priority
        self.vendorRegex = vendorRegex
        self.coopTip = coopTip
        self.contextTags = contextTags
        self.navigation = navigation
        self.preBossZones = preBossZones
        self.bossPrep = bossPrep
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        type = try c.decode(TriggerType.self, forKey: .type)
        title = try c.decode(String.self, forKey: .title)
        summary = try c.decodeIfPresent(String.self, forKey: .summary)
        tips = try c.decodeIfPresent([String].self, forKey: .tips)
        priority = try c.decodeIfPresent(Int.self, forKey: .priority)
        vendorRegex = try c.decodeIfPresent(String.self, forKey: .vendorRegex)
        coopTip = try c.decodeIfPresent(String.self, forKey: .coopTip)
        contextTags = try c.decodeIfPresent([String].self, forKey: .contextTags) ?? []
        navigation = try c.decodeIfPresent(NavigationHint.self, forKey: .navigation)
        preBossZones = try c.decodeIfPresent([String].self, forKey: .preBossZones)
        bossPrep = try c.decodeIfPresent(BossPrepProfile.self, forKey: .bossPrep)

        level = try c.decodeIfPresent(Int.self, forKey: .level)
        zonePattern = try c.decodeIfPresent(String.self, forKey: .zonePattern)
        bossName = try c.decodeIfPresent(String.self, forKey: .bossName)
        ocrKeywords = try c.decodeIfPresent([String].self, forKey: .ocrKeywords)
        itemClass = try c.decodeIfPresent(String.self, forKey: .itemClass)

        if let cond = try c.decodeIfPresent(TriggerCondition.self, forKey: .condition) {
            if level == nil { level = cond.level }
            if zonePattern == nil { zonePattern = cond.zoneContains }
            if ocrKeywords == nil, let txt = cond.textContains { ocrKeywords = [txt] }
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(type, forKey: .type)
        try c.encodeIfPresent(level, forKey: .level)
        try c.encodeIfPresent(zonePattern, forKey: .zonePattern)
        try c.encodeIfPresent(bossName, forKey: .bossName)
        try c.encodeIfPresent(ocrKeywords, forKey: .ocrKeywords)
        try c.encodeIfPresent(itemClass, forKey: .itemClass)
        try c.encode(title, forKey: .title)
        try c.encodeIfPresent(summary, forKey: .summary)
        try c.encodeIfPresent(tips, forKey: .tips)
        try c.encodeIfPresent(priority, forKey: .priority)
        try c.encodeIfPresent(vendorRegex, forKey: .vendorRegex)
        try c.encodeIfPresent(coopTip, forKey: .coopTip)
        try c.encode(contextTags, forKey: .contextTags)
        try c.encodeIfPresent(navigation, forKey: .navigation)
        try c.encodeIfPresent(preBossZones, forKey: .preBossZones)
        try c.encodeIfPresent(bossPrep, forKey: .bossPrep)
    }
}

struct GuideModule: Codable, Identifiable, Equatable, Sendable {
    var schemaType: String
    var guideId: String
    var title: String
    var category: GuideCategory
    var version: String?
    var gameVersion: String?
    var supportedGameVersions: [String]?
    var author: String?
    var description: String?
    var triggers: [GuideTrigger]

    var id: String { guideId }

    enum CodingKeys: String, CodingKey {
        case schemaType = "schema_type"
        case guideId = "guide_id"
        case title, category, version, author, description, triggers
        case gameVersion = "game_version"
        case supportedGameVersions = "supported_game_versions"
    }

    init(
        schemaType: String = "guide",
        guideId: String,
        title: String,
        category: GuideCategory = .campaign,
        version: String? = nil,
        gameVersion: String? = nil,
        supportedGameVersions: [String]? = nil,
        author: String? = nil,
        description: String? = nil,
        triggers: [GuideTrigger] = []
    ) {
        self.schemaType = schemaType
        self.guideId = guideId
        self.title = title
        self.category = category
        self.version = version
        self.gameVersion = gameVersion
        self.supportedGameVersions = supportedGameVersions
        self.author = author
        self.description = description
        self.triggers = triggers
    }

    func isCompatible(with version: String) -> Bool {
        GameVersionCompatibility.isCompatible(supportedVersions: supportedGameVersions, legacyGameVersion: gameVersion, with: version)
    }

    var versionBadge: String? {
        GameVersionCompatibility.badgeText(supportedVersions: supportedGameVersions, legacyGameVersion: gameVersion)
    }
}

// MARK: - Composed & Progress

struct ComposedOverlayCard: Equatable, Sendable {
    var triggerId: String
    var sourceGuideTitle: String?
    var sourceCategory: GuideCategory?
    var triggerType: TriggerType
    var title: String
    var summary: String?
    var generalTips: [String]
    var buildOverrideTips: [String]
    var gemMilestone: GemProgressionStep?
    var vendorRegex: String?
    var coopTip: String?
    var contextTags: [String]
    var navigation: NavigationHint?
    var bossPrep: BossPrepProfile?
}

struct ProgressState: Codable, Equatable, Sendable {
    var currentLevel: Int
    var currentZone: String
    var completedTriggerIds: Set<String>
    var activeTriggerId: String?
    var completedTipKeys: Set<String>
    var customLogPath: String?
    var activeBuildId: String?
    var enabledGuideIds: Set<String>
    var language: AppLanguage?
    var tradeLeague: String?
    var alwaysShowOverlay: Bool?
    var targetGameVersion: String?

    init(
        currentLevel: Int = 1,
        currentZone: String = "Desconhecida",
        completedTriggerIds: Set<String> = [],
        activeTriggerId: String? = nil,
        completedTipKeys: Set<String> = [],
        customLogPath: String? = nil,
        activeBuildId: String? = nil,
        enabledGuideIds: Set<String> = [],
        language: AppLanguage? = nil,
        tradeLeague: String? = nil,
        alwaysShowOverlay: Bool? = nil,
        targetGameVersion: String? = nil
    ) {
        self.currentLevel = currentLevel
        self.currentZone = currentZone
        self.completedTriggerIds = completedTriggerIds
        self.activeTriggerId = activeTriggerId
        self.completedTipKeys = completedTipKeys
        self.customLogPath = customLogPath
        self.activeBuildId = activeBuildId
        self.enabledGuideIds = enabledGuideIds
        self.language = language
        self.tradeLeague = tradeLeague
        self.alwaysShowOverlay = alwaysShowOverlay
        self.targetGameVersion = targetGameVersion
    }

    func tipKey(triggerId: String, tipIndex: Int) -> String {
        "\(triggerId)_tip_\(tipIndex)"
    }
}

// MARK: - Item Evaluation

struct MatchedStat: Equatable, Sendable {
    let statName: String
    let rawLine: String
    let weight: Double
}

struct ItemEvaluationResult: Identifiable, Equatable, Sendable {
    let id: UUID
    let itemName: String
    let itemClass: String
    let rarity: String
    let score: Double
    let isUpgrade: Bool
    let grade: String
    let matchedStats: [MatchedStat]
    let timestamp: Date

    init(
        id: UUID = UUID(),
        itemName: String,
        itemClass: String,
        rarity: String,
        score: Double,
        isUpgrade: Bool,
        grade: String,
        matchedStats: [MatchedStat],
        timestamp: Date = Date()
    ) {
        self.id = id
        self.itemName = itemName
        self.itemClass = itemClass
        self.rarity = rarity
        self.score = score
        self.isUpgrade = isUpgrade
        self.grade = grade
        self.matchedStats = matchedStats
        self.timestamp = timestamp
    }
}

// MARK: - Progress Store

final class GuideProgressStore: @unchecked Sendable {
    private let defaults: UserDefaults
    private let key = "scribehud_progress_state"
    private let lock = NSLock()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var state: ProgressState {
        get {
            lock.lock(); defer { lock.unlock() }
            guard let data = defaults.data(forKey: key),
                  let state = try? JSONDecoder().decode(ProgressState.self, from: data)
            else { return ProgressState() }
            return state
        }
        set {
            lock.lock(); defer { lock.unlock() }
            if let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: key)
            }
        }
    }
}

// MARK: - Storage

enum ScribeStorage {
    private static var baseDirectory: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return appSupport.appendingPathComponent("ScribeHUD", isDirectory: true)
    }

    static var buildsDirectory: URL { baseDirectory.appendingPathComponent("Builds", isDirectory: true) }
    static var guidesDirectory: URL { baseDirectory.appendingPathComponent("Guides", isDirectory: true) }

    static func ensureDirectories() throws {
        try FileManager.default.createDirectory(at: buildsDirectory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: guidesDirectory, withIntermediateDirectories: true)
        seedIfNeeded()
    }

    private static func seedIfNeeded() {
        let seeds: [(name: String, dir: URL)] = [
            ("infernalist_army_1_0.json", buildsDirectory),
            ("campaign_acts_1_6.json", guidesDirectory),
            ("forgemaster_craft_1_0.json", guidesDirectory)
        ]
        for seed in seeds {
            let dest = seed.dir.appendingPathComponent(seed.name)
            guard !FileManager.default.fileExists(atPath: dest.path) else { continue }
            if let url = findResource(named: seed.name) {
                try? FileManager.default.copyItem(at: url, to: dest)
            }
        }
    }

    private static func findResource(named name: String) -> URL? {
        let bundles: [Bundle]
        #if SWIFT_PACKAGE
        bundles = [Bundle.module, Bundle.main]
        #else
        bundles = [Bundle.main]
        #endif
        for bundle in bundles {
            if let url = bundle.url(forResource: name, withExtension: nil) { return url }
            if let url = bundle.url(forResource: name, withExtension: nil, subdirectory: "Builds") { return url }
            if let url = bundle.url(forResource: name, withExtension: nil, subdirectory: "Guides") { return url }
        }
        return nil
    }

    static func loadAllBuilds() -> [BuildProfile] {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: buildsDirectory, includingPropertiesForKeys: nil
        ) else { return [] }
        return files
            .filter { $0.pathExtension == "json" }
            .compactMap { try? loadBuild(from: $0) }
    }

    static func loadAllGuides() -> [GuideModule] {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: guidesDirectory, includingPropertiesForKeys: nil
        ) else { return [] }
        return files
            .filter { $0.pathExtension == "json" }
            .compactMap { try? loadGuide(from: $0) }
    }

    static func loadBuild(from url: URL) throws -> BuildProfile {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(BuildProfile.self, from: data)
    }

    static func loadGuide(from url: URL) throws -> GuideModule {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(GuideModule.self, from: data)
    }

    static func saveBuild(_ build: BuildProfile) throws -> URL {
        let url = buildsDirectory.appendingPathComponent("\(build.buildId).json")
        let data = try JSONEncoder().encode(build)
        try data.write(to: url, options: .atomic)
        return url
    }
}
