import SwiftUI

struct ImportBuildView: View {
    @ObservedObject var engine: GuideEngine
    var onDismiss: (() -> Void)? = nil

    enum ImportTab: String, CaseIterable, Identifiable {
        case pob2 = "Path of Building 2"
        case web = "URL Externa (Web)"
        case editor = "Editor Rápido / JSON"
        var id: String { rawValue }
    }

    @State private var selectedTab: ImportTab = .pob2

    // PoB2 state
    @State private var pobCode: String = ""
    @State private var pobStatus: (message: String, isError: Bool)? = nil

    // Web state
    @State private var webURL: String = ""
    @State private var isWebLoading: Bool = false
    @State private var webStatus: (message: String, isError: Bool)? = nil

    // Editor draft state
    @State private var draftTitle: String = ""
    @State private var draftClass: String = ""
    @State private var draftAscendancy: String = ""
    @State private var draftVendorRegex: String = ""
    @State private var draftExternalURL: String = ""
    @State private var draftBuildWeights: String = "{}"
    @State private var draftSituationalOverrides: String = "{}"
    @State private var saveError: String? = nil

    var body: some View {
        VStack(spacing: 16) {
            Text("Vincular / Importar Build")
                .font(.title2.bold())

            Picker("", selection: $selectedTab) {
                ForEach(ImportTab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)

            switch selectedTab {
            case .pob2:   pob2Tab
            case .web:    webTab
            case .editor: editorTab
            }

            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(minWidth: 580, minHeight: 520)
        .onAppear(perform: initializeDraft)
    }

    // MARK: - PoB2 Tab

    private var pob2Tab: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cole o código de importação Base64 do Path of Building 2:")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            TextEditor(text: $pobCode)
                .font(.system(.body, design: .monospaced))
                .frame(minHeight: 200)
                .border(Color.gray.opacity(0.3))
                .overlay(alignment: .topLeading) {
                    if pobCode.isEmpty {
                        Text("Base64 PoB2 import code…")
                            .foregroundStyle(.tertiary)
                            .padding(8)
                            .allowsHitTesting(false)
                    }
                }

            HStack(spacing: 12) {
                Button("Decodificar PoB2") {
                    decodePoB2()
                }
                .keyboardShortcut(.defaultAction)

                if let status = pobStatus {
                    Text(status.message)
                        .font(.caption)
                        .foregroundStyle(status.isError ? .red : .green)
                        .lineLimit(2)
                }
            }
        }
    }

    // MARK: - Web Tab

    private var webTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cole uma URL de guia externo (Maxroll, Mobalytics, etc.):")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            TextField("https://…", text: $webURL)
                .textFieldStyle(.roundedBorder)
                .font(.system(.body, design: .monospaced))

            HStack(spacing: 12) {
                Button {
                    extractFromWeb()
                } label: {
                    HStack {
                        if isWebLoading {
                            ProgressView().controlSize(.small)
                        }
                        Text(isWebLoading ? "Extraindo…" : "Extrair da Web")
                    }
                }
                .disabled(isWebLoading || webURL.isEmpty)
                .keyboardShortcut(.defaultAction)

                if let status = webStatus {
                    Text(status.message)
                        .font(.caption)
                        .foregroundStyle(status.isError ? .red : .green)
                        .lineLimit(2)
                }
            }
        }
    }

    // MARK: - Editor Tab

    private var editorTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                GridRow {
                    Text("Título").gridColumnAlignment(.trailing)
                    TextField("Nome da build", text: $draftTitle)
                }
                GridRow {
                    Text("Classe").gridColumnAlignment(.trailing)
                    TextField("Ex: Necromancer", text: $draftClass)
                }
                GridRow {
                    Text("Ascendência").gridColumnAlignment(.trailing)
                    TextField("Ex: Lich", text: $draftAscendancy)
                }
                GridRow {
                    Text("vendor_regex").gridColumnAlignment(.trailing)
                    TextField("Regex para vendor items", text: $draftVendorRegex)
                }
                GridRow {
                    Text("URL Externa").gridColumnAlignment(.trailing)
                    TextField("https://…", text: $draftExternalURL)
                }
            }
            .font(.callout)

            labeledJSONEditor(label: "build_weights", text: $draftBuildWeights, height: 100)
            labeledJSONEditor(label: "situational_overrides", text: $draftSituationalOverrides, height: 100)

            HStack {
                if let err = saveError {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .lineLimit(2)
                }
                Spacer()
                Button("Cancelar") { onDismiss?() }
                    .keyboardShortcut(.cancelAction)
                Button("Salvar e Ativar Build") {
                    saveAndActivate()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
    }

    private func labeledJSONEditor(label: String, text: Binding<String>, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            TextEditor(text: text)
                .font(.system(.caption, design: .monospaced))
                .frame(height: height)
                .border(Color.gray.opacity(0.3))
        }
    }

    // MARK: - Actions

    private func initializeDraft() {
        guard let build = engine.activeBuild else { return }
        populateDraft(from: build)
    }

    private func decodePoB2() {
        pobStatus = ("Decodificando PoB2 / pobb.in...", false)
        Task {
            do {
                let profile = try await BuildImporter.importFromPoBOrPobbIn(pobCode)
                await MainActor.run {
                    populateDraft(from: profile)
                    pobStatus = ("Build decodificada com sucesso!", false)
                    webStatus = nil
                    selectedTab = .editor
                }
            } catch {
                await MainActor.run {
                    pobStatus = ("Erro ao decodificar: \(error.localizedDescription)", true)
                }
            }
        }
    }

    private func extractFromWeb() {
        isWebLoading = true
        webStatus = nil
        Task {
            do {
                let profile = try await BuildImporter.importFromWebURL(webURL)
                await MainActor.run {
                    populateDraft(from: profile)
                    webStatus = ("Build extraída da web!", false)
                    isWebLoading = false
                    selectedTab = .editor
                }
            } catch {
                await MainActor.run {
                    webStatus = ("Erro: \(error.localizedDescription)", true)
                    isWebLoading = false
                }
            }
        }
    }

    private func populateDraft(from profile: BuildProfile) {
        draftTitle = profile.title
        draftClass = profile.characterClass
        draftAscendancy = profile.ascendancy ?? ""
        draftVendorRegex = profile.vendorRegex ?? ""
        draftExternalURL = profile.source?.externalURL ?? ""
        draftBuildWeights = prettyJSON(profile.buildWeights)
        draftSituationalOverrides = prettyJSON(profile.situationalOverrides)
        saveError = nil
    }

    private func saveAndActivate() {
        do {
            let weights = try JSONDecoder().decode([String: [String: Double]].self, from: Data(draftBuildWeights.utf8))
            let overrides = try JSONDecoder().decode([String: [String]].self, from: Data(draftSituationalOverrides.utf8))
            let slug = draftTitle.lowercased().replacingOccurrences(of: "[^a-z0-9]+", with: "_", options: .regularExpression)
            let buildId = slug.isEmpty ? "custom_build_\(Int(Date().timeIntervalSince1970))" : slug
            let extURL = draftExternalURL.trimmingCharacters(in: .whitespacesAndNewlines)
            let profile = BuildProfile(
                buildId: buildId,
                title: draftTitle.isEmpty ? "Build Customizada" : draftTitle,
                author: "Local",
                gameVersion: "1.0.0",
                source: BuildSource(
                    platform: extURL.isEmpty ? "local" : "web",
                    externalURL: extURL.isEmpty ? nil : extURL,
                    rawImportCode: pobCode.isEmpty ? nil : pobCode
                ),
                characterClass: draftClass.isEmpty ? "Witch" : draftClass,
                ascendancy: draftAscendancy.isEmpty ? nil : draftAscendancy,
                vendorRegex: draftVendorRegex.isEmpty ? nil : draftVendorRegex,
                buildWeights: weights,
                gemProgression: engine.activeBuild?.gemProgression ?? [],
                situationalOverrides: overrides
            )
            try engine.saveAndActivateBuild(profile)
            onDismiss?()
        } catch {
            saveError = "Falha ao salvar: \(error.localizedDescription)"
        }
    }

    // MARK: - JSON Helpers

    private static func parseJSON(_ string: String) throws -> [String: Any] {
        let data = Data(string.trimmingCharacters(in: .whitespacesAndNewlines).utf8)
        guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw BuildImporter.Error.invalidJSON
        }
        return obj
    }

    private func prettyJSON(_ value: Any) -> String {
        guard let data = try? JSONSerialization.data(
            withJSONObject: value,
            options: [.prettyPrinted, .sortedKeys]
        ), let str = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return str
    }
}

// MARK: - BuildImporter Error (if not already defined)

extension BuildImporter {
    enum Error: LocalizedError {
        case invalidJSON
        case emptyInput
        case networkFailure(String)

        var errorDescription: String? {
            switch self {
            case .invalidJSON: return "JSON inválido."
            case .emptyInput: return "Entrada vazia."
            case .networkFailure(let msg): return "Falha de rede: \(msg)"
            }
        }
    }
}
