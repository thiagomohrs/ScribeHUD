import Foundation

// MARK: - CharacterExportBundle

struct CharacterExportBundle: Codable, Sendable {
    let exportedAt: Date
    let character: CharacterProfile
    let build: BuildProfile?
}

// MARK: - ProgressExporter

enum ProgressExporter {

    // MARK: Markdown

    static func generateMarkdown(
        character: CharacterProfile,
        build: BuildProfile?,
        weakSlots: [WeakSlotReport]
    ) -> String {
        var lines: [String] = []

        // Header
        lines.append("# 📜 ScribeHUD — Resumo de Progresso")
        lines.append("")

        // Character info
        lines.append("## 🧙 Personagem")
        lines.append("")
        lines.append("| Campo | Valor |")
        lines.append("|-------|-------|")
        lines.append("| **Nome** | \(character.name) |")
        lines.append("| **Nível** | \(character.currentLevel) |")
        lines.append("| **Zona** | \(character.currentZone) |")
        if let build {
            lines.append("| **Build** | \(build.title) |")
            lines.append("| **Classe** | \(build.characterClass) |")
            lines.append("| **Ascendência** | \(build.ascendancy ?? "—") |")
        }
        lines.append("")

        // Splits
        lines.append("## ⏱️ Splits")
        lines.append("")
        let sortedActs = character.splitTimes.actDurations.keys.sorted()
        if sortedActs.isEmpty && character.splitTimes.totalCampaignElapsed == 0 {
            lines.append("_Nenhum split registrado._")
        } else {
            lines.append("| Ato | Duração |")
            lines.append("|-----|---------|")
            for act in sortedActs {
                let dur = character.splitTimes.actDurations[act] ?? 0
                lines.append("| Ato \(act) | \(SplitTimerManager.formatDuration(dur)) |")
            }
            lines.append("| **Total** | **\(SplitTimerManager.formatDuration(character.splitTimes.totalCampaignElapsed))** |")
        }
        lines.append("")

        // Milestones
        lines.append("## 🏆 Marcos")
        lines.append("")
        lines.append("- **Triggers completados:** \(character.completedTriggerIDs.count)")
        let ascCount = character.completedTriggerIDs.filter { $0.contains("ascendancy") }.count
        lines.append("- **Testes de Ascendência concluídos:** \(ascCount)")
        lines.append("")

        // Gear Audit
        lines.append("## 🛡️ Auditoria de Equipamento")
        lines.append("")

        let inspected = character.equippedGear.values.sorted { $0.score > $1.score }
        if !inspected.isEmpty {
            lines.append("### Slots Mais Fortes")
            lines.append("")
            for item in inspected.prefix(5) {
                lines.append("- **\(item.slot)** (\(item.itemName)) — score \(String(format: "%.1f", item.score))")
            }
            lines.append("")
        }

        if !weakSlots.isEmpty {
            lines.append("### Slots Fracos (precisam de upgrade)")
            lines.append("")
            for weak in weakSlots {
                lines.append("- **\(weak.slot)** — \(weak.reason)")
            }
            lines.append("")
        } else if inspected.isEmpty {
            lines.append("_Nenhum dado de equipamento disponível._")
            lines.append("")
        }

        // Footer
        lines.append("---")
        lines.append("_Exportado em \(Date().formatted(date: .abbreviated, time: .shortened)) via ScribeHUD_")

        return lines.joined(separator: "\n")
    }

    // MARK: JSON

    static func encodeJSONBundle(
        character: CharacterProfile,
        build: BuildProfile?
    ) throws -> Data {
        let bundle = CharacterExportBundle(
            exportedAt: Date(),
            character: character,
            build: build
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        return try encoder.encode(bundle)
    }
}
