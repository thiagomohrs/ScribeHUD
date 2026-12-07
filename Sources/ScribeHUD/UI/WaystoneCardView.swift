import SwiftUI

struct WaystoneCardView: View {
    let result: WaystoneEvaluationResult
    let isInteractive: Bool
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            statPills
            matchColumns
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.quaternary))
    }

    private var header: some View {
        HStack(spacing: 5) {
            Image(systemName: "map.fill")
                .foregroundStyle(.orange)
            Text(result.name)
                .font(.subheadline.bold())
                .lineLimit(1)
                .truncationMode(.tail)
            tierPill.fixedSize()
            if result.isCorrupted {
                Text("Corrupted")
                    .font(.caption2.bold())
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 5).padding(.vertical, 2)
                    .background(.red.opacity(0.2), in: Capsule())
                    .foregroundStyle(.red)
            }
            Spacer(minLength: 2)
            riskBadge.fixedSize()
            if isInteractive {
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var tierPill: some View {
        Text("T\(result.tier)")
            .font(.caption2.bold())
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(.blue.opacity(0.2), in: Capsule())
            .foregroundStyle(.blue)
    }

    private var rarityPill: some View {
        Text(result.rarity)
            .font(.caption2.bold())
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(.purple.opacity(0.2), in: Capsule())
            .foregroundStyle(.purple)
    }

    private var riskBadge: some View {
        Text(result.riskLevel.displayName)
            .font(.caption.bold())
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(riskColor.opacity(0.2), in: Capsule())
            .foregroundStyle(riskColor)
    }

    private var riskColor: Color {
        switch result.riskLevel {
        case .safe: .green
        case .caution: .orange
        case .dangerous: .red
        }
    }

    private var statPills: some View {
        HStack(spacing: 6) {
            if let v = result.itemRarityBonus { statPill("IIR +\(v)%", .cyan) }
            if let v = result.packSizeBonus { statPill("Pack +\(v)%", .teal) }
            if let v = result.waystoneDropBonus { statPill("Waystones +\(v)%", .orange) }
        }
    }

    private func statPill(_ label: String, _ color: Color) -> some View {
        Text(label)
            .font(.caption2.bold())
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }

    private var matchColumns: some View {
        HStack(alignment: .top, spacing: 8) {
            matchColumn(title: "Evitar", items: result.avoidMatches,
                        fallback: "Nenhum perigo detectado", tint: .red)
            matchColumn(title: "Procurar", items: result.seekMatches,
                        fallback: "Sem bônus destacados", tint: .green)
        }
    }

    private func matchColumn(title: String, items: [String], fallback: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption.bold()).foregroundStyle(tint)
            if items.isEmpty {
                Text(fallback).font(.caption2).foregroundStyle(.secondary)
            } else {
                ForEach(items, id: \.self) { item in
                    Text("• \(item)").font(.caption2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(tint.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
    }
}
