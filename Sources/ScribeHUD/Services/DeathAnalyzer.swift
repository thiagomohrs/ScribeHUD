import Foundation

struct EquippedItemSnapshot: Codable, Equatable, Sendable {
    let slot: String
    let itemName: String
    let itemLevel: Int?
    let hasLife: Bool
    let hasEnergyShield: Bool
    let hasResistance: Bool
    let score: Double
    let inspectedAt: Date
}

struct WeakSlotReport: Identifiable, Equatable, Sendable {
    var id: String { slot }
    let slot: String
    let reason: String
    let itemLevel: Int?
}

struct DeathRecapAdvice: Equatable, Sendable {
    let damageType: String
    let explanation: String
    let mitigationTips: [String]
}

struct DeathAnalysisReport: Identifiable, Equatable, Sendable {
    let id: UUID = UUID()
    let characterName: String
    let playerLevel: Int
    let zone: String
    let weakSlots: [WeakSlotReport]
    var recapAdvice: DeathRecapAdvice?
    let timestamp: Date = Date()
}

final class EquippedGearTracker {
    private let defaults: UserDefaults
    private let key = "ScribeHUD.EquippedGear.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func record(slot: String, itemName: String, itemLevel: Int?, rawLines: [String], score: Double) {
        let hasLife = rawLines.contains { $0.localizedCaseInsensitiveContains("life") || $0.localizedCaseInsensitiveContains("vida") }
        let hasEnergyShield = rawLines.contains { $0.localizedCaseInsensitiveContains("energy shield") || $0.localizedCaseInsensitiveContains("escudo de energia") }
        let hasResistance = rawLines.contains {
            $0.localizedCaseInsensitiveContains("resistance") ||
            $0.localizedCaseInsensitiveContains("resistência") ||
            $0.localizedCaseInsensitiveContains("resist")
        }

        let snapshot = EquippedItemSnapshot(
            slot: slot,
            itemName: itemName,
            itemLevel: itemLevel,
            hasLife: hasLife,
            hasEnergyShield: hasEnergyShield,
            hasResistance: hasResistance,
            score: score,
            inspectedAt: Date()
        )

        var all = allSnapshots()
        all[slot] = snapshot
        persist(all)
    }

    func allSnapshots() -> [String: EquippedItemSnapshot] {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode([String: EquippedItemSnapshot].self, from: data)
        else { return [:] }
        return decoded
    }

    func clear() {
        defaults.removeObject(forKey: key)
    }

    private func persist(_ snapshots: [String: EquippedItemSnapshot]) {
        guard let data = try? JSONEncoder().encode(snapshots) else { return }
        defaults.set(data, forKey: key)
    }
}

enum DeathAnalyzer {
    private static let defensiveSlots: Set<String> = [
        "Helmet", "Body Armour", "Gloves", "Boots", "Belt", "Ring", "Amulet"
    ]

    static func auditGear(snapshots: [String: EquippedItemSnapshot], playerLevel: Int) -> [WeakSlotReport] {
        var reports: [WeakSlotReport] = []

        for (slot, snap) in snapshots.sorted(by: { $0.key < $1.key }) {
            let levelGap = snap.itemLevel.map { playerLevel - $0 }
            let isDefensive = defensiveSlots.contains(slot)
            let missingDefense = isDefensive && !snap.hasLife && !snap.hasEnergyShield && !snap.hasResistance

            guard levelGap.map({ $0 >= 12 }) == true || missingDefense else { continue }

            let reason: String
            if let gap = levelGap, gap >= 12, missingDefense, let ilvl = snap.itemLevel {
                reason = "\(slot) (ilvl \(ilvl)) está \(gap) níveis abaixo do seu nível \(playerLevel) e sem resistências."
            } else if let gap = levelGap, gap >= 12, let ilvl = snap.itemLevel {
                reason = "\(slot) (ilvl \(ilvl)) está \(gap) níveis abaixo do seu nível \(playerLevel)."
            } else {
                reason = "\(slot) não tem vida, escudo de energia nem resistências."
            }

            reports.append(WeakSlotReport(slot: slot, reason: reason, itemLevel: snap.itemLevel))
        }

        return reports
    }

    static func analyzeDeathRecapOCR(_ text: String) -> DeathRecapAdvice? {
        let lower = text.lowercased()

        let patterns: [(type: String, keywords: [String], explanation: String, tips: [String])] = [
            (
                "Fogo",
                ["fire", "fogo", "ignite", "ignição"],
                "Você foi morto por dano de fogo.",
                ["Cap 75% de resistência elemental", "Adicione resistência a fogo em anéis/amuletos", "Use flasks de cura para sobreviver a ignições"]
            ),
            (
                "Gelo",
                ["cold", "gelo", "frost", "congelamento"],
                "Você foi morto por dano de gelo.",
                ["Cap 75% de resistência elemental", "Adicione resistência a gelo em anéis/amuletos", "Evite ficar congelado — use flasks de cura"]
            ),
            (
                "Raio",
                ["lightning", "raio", "shock", "choque"],
                "Você foi morto por dano de raio.",
                ["Cap 75% de resistência elemental", "Adicione resistência a raio em anéis/amuletos", "Use flasks de cura e charms de redução de dano"]
            ),
            (
                "Caos",
                ["chaos", "caos"],
                "Você foi morto por dano de caos.",
                ["Adicione resistência a caos em anéis/amuletos", "Use Life para mitigar dano de caos", "Charms com redução de dano de caos ajudam muito"]
            ),
            (
                "Físico",
                ["physical", "físico", "físico"],
                "Você foi morto por dano físico.",
                ["Aumente Armadura e Evasão", "Use itens com redução de dano físico", "Life + Armadura é a base da mitigação física"]
            ),
            (
                "DoT",
                ["bleed", "poison", "veneno", "degeneration", "degeneração", "dot"],
                "Você foi morto por dano ao longo do tempo (DoT).",
                ["Use Life para regenerar dano contínuo", "Flasks de cura ajudam a limpar DoTs", "Adicione redução de dano de DoT em charms"]
            ),
        ]

        for pattern in patterns {
            if pattern.keywords.contains(where: { lower.contains($0) }) {
                return DeathRecapAdvice(
                    damageType: pattern.type,
                    explanation: pattern.explanation,
                    mitigationTips: pattern.tips
                )
            }
        }

        return nil
    }
}
