import Foundation

// MARK: - SplitSnapshot

struct SplitSnapshot: Codable, Equatable, Sendable {
    var currentAct: Int = 1
    var actDurations: [Int: TimeInterval] = [:]
    var currentActElapsed: TimeInterval = 0
    var totalCampaignElapsed: TimeInterval = 0
    var isRunning: Bool = false
}

// MARK: - CharacterProfile

struct CharacterProfile: Codable, Identifiable, Equatable, Sendable {
    var id: String { name }

    var name: String
    var currentLevel: Int = 1
    var currentZone: String = "Desconhecida"
    var linkedBuildID: String? = nil
    var enabledGuideIDs: Set<String> = []
    var completedTriggerIDs: Set<String> = []
    var completedTipKeys: Set<String> = []
    var equippedGear: [String: EquippedItemSnapshot] = [:]
    var splitTimes: SplitSnapshot = SplitSnapshot()
    var lastSeenAt: Date = Date()

    init(
        name: String,
        currentLevel: Int = 1,
        currentZone: String = "Desconhecida",
        linkedBuildID: String? = nil,
        enabledGuideIDs: Set<String> = [],
        completedTriggerIDs: Set<String> = [],
        completedTipKeys: Set<String> = [],
        equippedGear: [String: EquippedItemSnapshot] = [:],
        splitTimes: SplitSnapshot = SplitSnapshot(),
        lastSeenAt: Date = Date()
    ) {
        self.name = name
        self.currentLevel = currentLevel
        self.currentZone = currentZone
        self.linkedBuildID = linkedBuildID
        self.enabledGuideIDs = enabledGuideIDs
        self.completedTriggerIDs = completedTriggerIDs
        self.completedTipKeys = completedTipKeys
        self.equippedGear = equippedGear
        self.splitTimes = splitTimes
        self.lastSeenAt = lastSeenAt
    }
}

// MARK: - CharacterProfileStore

final class CharacterProfileStore: @unchecked Sendable {
    private static let storageKey = "ScribeHUD.CharacterProfiles.v1"

    private let defaults: UserDefaults
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.encoder = JSONEncoder()
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601
    }

    func loadAll() -> [String: CharacterProfile] {
        guard
            let data = defaults.data(forKey: Self.storageKey),
            let profiles = try? decoder.decode([String: CharacterProfile].self, from: data)
        else {
            return [:]
        }
        return profiles
    }

    func save(_ profiles: [String: CharacterProfile]) {
        do {
            let data = try encoder.encode(profiles)
            defaults.set(data, forKey: Self.storageKey)
        } catch {
            assertionFailure("Failed to encode CharacterProfiles: \(error)")
        }
    }

    func reset() {
        defaults.removeObject(forKey: Self.storageKey)
    }
}
