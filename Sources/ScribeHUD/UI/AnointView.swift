import SwiftUI

struct AnointView: View {
    @ObservedObject var engine: GuideEngine
    @State private var selectedTab: Int = 0
    @State private var searchText: String = ""
    @State private var onlyBuildRelevant: Bool = false
    @State private var inventory: [String: Int] = {
        var d: [String: Int] = [:]
        for e in DistilledEmotion.allCases { d[e.rawValue] = 0 }
        return d
    }()

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $selectedTab) {
                Text("Por Nó Notável / Build").tag(0)
                Text("Minhas Emoções").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.top, 8)

            if selectedTab == 0 { buildTab } else { emotionTab }
        }
        .background(Color(red: 0.11, green: 0.11, blue: 0.13))
        .preferredColorScheme(.dark)
        .frame(minWidth: 480, minHeight: 400)
    }

    // MARK: - Tab 0
    private var buildTab: some View {
        VStack(spacing: 8) {
            HStack {
                TextField("Buscar nó notável ou efeito…", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                Toggle("Apenas relevantes para a Build ativa", isOn: $onlyBuildRelevant)
                    .toggleStyle(.switch)
                    .font(.caption)
            }
            .padding(.horizontal)

            let results = AnointCalculator.search(
                recipes: engine.anointRecipes,
                query: searchText,
                buildKeywords: engine.activeBuildKeywords,
                onlyBuildRelevant: onlyBuildRelevant
            )

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(results) { recipe in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(recipe.notable)
                                .font(.subheadline.bold())
                            HStack(spacing: 6) {
                                ForEach(Array(recipe.emotions.enumerated()), id: \.offset) { _, emotionName in
                                    let color = DistilledEmotion(rawValue: emotionName).map(emotionColor) ?? .gray
                                    Text(emotionName)
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6).padding(.vertical, 2)
                                        .background(color.opacity(0.25))
                                        .foregroundColor(color)
                                        .clipShape(Capsule())
                                }
                            }
                            Text(recipe.effect)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.05)))
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 12)
            }
        }
    }

    // MARK: - Tab 1
    private var emotionTab: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(DistilledEmotion.allCases, id: \.self) { e in
                    HStack {
                        Text(e.rawValue)
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button("−") { decrement(e) }
                            .buttonStyle(.bordered)
                        Text("\(inventory[e.rawValue] ?? 0)")
                            .font(.body.monospacedDigit())
                            .frame(width: 28)
                        Button("+") { inventory[e.rawValue, default: 0] += 1 }
                            .buttonStyle(.bordered)
                    }
                }
            }
            .padding(.horizontal)

            Button("Limpar") { for e in DistilledEmotion.allCases { inventory[e.rawValue] = 0 } }
                .buttonStyle(.bordered)

            Divider()

            let craftable = AnointCalculator.craftableRecipes(from: engine.anointRecipes, inventory: inventory)
            if craftable.isEmpty {
                Text("Adicione emoções acima para ver receitas viáveis.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 20)
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(craftable) { r in
                            HStack {
                                Text(r.notable).font(.caption.bold())
                                Spacer()
                                Text(r.effect).font(.caption2).foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(Color(nsColor: .controlBackgroundColor))
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }

    private func decrement(_ e: DistilledEmotion) {
        inventory[e.rawValue] = max(0, (inventory[e.rawValue] ?? 0) - 1)
    }

    private func emotionColor(_ e: DistilledEmotion) -> Color {
        switch e {
        case .ire: .red
        case .guilt: .blue
        case .greed: .yellow
        case .paranoia: .teal
        case .envy: .green
        case .disgust: .mint
        case .despair: .purple
        case .fear: .orange
        case .suffering: .pink
        case .isolation: .indigo
        }
    }
}
