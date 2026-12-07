import SwiftUI

struct PermanentRewardsView: View {
    @ObservedObject var engine: GuideEngine
    @State private var selectedFilter: PermanentRewardFilter = .all
    @State private var searchText: String = ""

    private var filtered: [PermanentReward] {
        PermanentRewardsLoader.filter(
            engine.permanentRewards,
            completedIds: engine.completedRewardIds,
            currentAct: engine.estimatedCurrentAct,
            filter: selectedFilter,
            search: searchText
        )
    }

    private var grouped: [(act: Int, rewards: [PermanentReward])] {
        (1...6).compactMap { act in
            let items = filtered.filter { $0.act == act }
            return items.isEmpty ? nil : (act, items)
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            header
            filterBar
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(grouped, id: \.act) { group in
                        actSection(group)
                    }
                }
                .padding(.horizontal)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor).opacity(0.95))
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            Text("Recompensas Permanentes (Atos 1–6)")
                .font(.headline)
            Spacer()
            HStack(spacing: 8) {
                pill(text: "\(engine.completedRewardIds.count)/\(engine.permanentRewards.count)")
                pill(text: "Ato \(engine.estimatedCurrentAct)")
            }
        }
        .padding(.horizontal)
        .padding(.top, 10)
    }

    private var filterBar: some View {
        VStack(spacing: 8) {
            Picker("", selection: $selectedFilter) {
                ForEach(PermanentRewardFilter.allCases, id: \.self) { f in
                    Text(f.rawValue).tag(f)
                }
            }
            .pickerStyle(.segmented)

            TextField("Buscar zona, chefe ou bônus...", text: $searchText)
                .textFieldStyle(.roundedBorder)
        }
        .padding(.horizontal)
    }

    private func actSection(_ group: (act: Int, rewards: [PermanentReward])) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Ato \(group.act)")
                .font(.subheadline.bold())
                .foregroundStyle(.secondary)
            ForEach(group.rewards) { reward in
                rewardRow(reward)
            }
        }
    }

    private func rewardRow(_ reward: PermanentReward) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Button {
                engine.togglePermanentReward(id: reward.id)
            } label: {
                Image(systemName: engine.completedRewardIds.contains(reward.id)
                      ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(engine.completedRewardIds.contains(reward.id) ? .green : .secondary)
            }
            .buttonStyle(.plain)

            typeBadge(reward.rewardType)

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(reward.rewardValue).font(.caption.bold())
                    Text(reward.bossOrQuest).font(.caption)
                }
                Text(reward.zoneName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(reward.howToGet)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(2)
            }

            Spacer()

            Button {
                engine.pinTrigger(id: reward.triggerId)
            } label: {
                Image(systemName: "pin.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            .buttonStyle(.plain)
            .help("Fixar no Overlay")
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .controlBackgroundColor)))
    }

    private func typeBadge(_ type: String) -> some View {
        Image(systemName: icon(for: type))
            .font(.caption)
            .foregroundStyle(color(for: type))
            .frame(width: 24, height: 24)
            .background(Circle().fill(color(for: type).opacity(0.15)))
    }

    private func icon(for type: String) -> String {
        switch type.lowercased() {
        case "spirit": return "sparkles"
        case "passive": return "bolt.fill"
        default: return "shield.fill"
        }
    }

    private func color(for type: String) -> Color {
        switch type.lowercased() {
        case "spirit": return .purple
        case "passive": return .yellow
        default: return .cyan
        }
    }

    private func pill(text: String) -> some View {
        Text(text)
            .font(.caption.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(Color.accentColor.opacity(0.2)))
            .foregroundStyle(.primary)
    }
}
