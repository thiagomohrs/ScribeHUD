import SwiftUI
import AppKit

struct OnboardingView: View {
    @ObservedObject var engine: GuideEngine
    var onComplete: (() -> Void)? = nil
    @State private var step: Int = 0

    var body: some View {
        VStack(spacing: 24) {
            stepDots
            stepContent
            Spacer()
            navigationButtons
        }
        .padding(28)
        .frame(width: 540, height: 430)
    }

    private var stepDots: some View {
        HStack(spacing: 10) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(i == step ? Color.accentColor : .gray.opacity(0.25))
                    .frame(width: 10, height: 10)
                    .animation(.easeInOut(duration: 0.2), value: step)
            }
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case 0: stepDetection
        case 1: stepPermissions
        default: stepInteractive
        }
    }

    // MARK: - Step 1: Client.txt Detection
    private var stepDetection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Passo 1 — Detecção do Client.txt")
                .font(.headline)

            if let path = engine.logFilePath {
                Label(path, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.callout)
                    .lineLimit(1)
                    .truncationMode(.middle)
            } else {
                HStack(spacing: 12) {
                    Label("Client.txt não encontrado", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .font(.callout)
                    Button("Selecionar Client.txt...") {
                        engine.selectCustomLogFile()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

            Text("O ScribeHUD lê o log de console do PoE 2 para extrair splits. Nenhum dado sai da sua máquina.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Step 2: Permissions & ToS
    private var stepPermissions: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Passo 2 — Permissões & Conformidade ToS")
                .font(.headline)

            VStack(alignment: .leading, spacing: 8) {
                Label("Nunca lê memória do processo", systemImage: "lock.shield")
                Label("Nunca faz polling de tela ou clipboard", systemImage: "eye.slash")
                Label("100% manual via hotkeys ⌥I e ⌥S", systemImage: "keyboard")
            }
            .font(.callout)

            Button {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                Label("Abrir Ajustes de Gravação de Tela", systemImage: "gearshape")
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Step 3: Interactive Shortcut Tests
    private var stepInteractive: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Passo 3 — Teste Interativo de Atalhos")
                .font(.headline)

            shortcutCard(
                label: "⌥G — Modo Interativo",
                description: "Ativa/desativa modo de gravação interativa"
            ) { engine.toggleInteractiveMode() }

            shortcutCard(
                label: "⌥R — Copiar Regex de Vendor",
                description: "Copia o regex de vendor para o clipboard"
            ) { engine.copyVendorRegex() }

            shortcutCard(
                label: "⌥I — Copiar Cetro de Exemplo & Avaliar",
                description: "Insere um Sceptre de exemplo no clipboard e inspeciona"
            ) {
                let sample = "Sceptre of the Fallen | Rarity: Rare | Damage: 24-37 Physical"
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(sample, forType: .string)
                engine.inspectClipboardItem()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func shortcutCard(label: String, description: String, action: @escaping () -> Void) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.callout.weight(.medium))
                Text(description).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Testar", action: action)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
        }
        .padding(10)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Navigation
    private var navigationButtons: some View {
        HStack {
            if step > 0 {
                Button("Voltar") { withAnimation { step -= 1 } }
                    .buttonStyle(.bordered)
            }
            Spacer()
            if step < 2 {
                Button("Próximo") { withAnimation { step += 1 } }
                    .buttonStyle(.borderedProminent)
            } else {
                Button("Concluir") {
                    engine.completeOnboarding()
                    onComplete?()
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}

// MARK: - Split History View

struct SplitHistoryView: View {
    @ObservedObject var engine: GuideEngine

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Text("Histórico de Splits por Personagem")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(engine.characters) { character in
                    characterRow(character)
                }
            }
            .padding(16)
        }
        .frame(minWidth: 420, minHeight: 320)
    }

    private func characterRow(_ character: CharacterProfile) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(character.name).font(.callout.weight(.semibold))
                Text("Nv. \(character.currentLevel)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if let build = character.linkedBuildID {
                    Text(build)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.blue.opacity(0.15), in: Capsule())
                }
            }

            HStack(spacing: 16) {
                ForEach(character.splitTimes.actDurations.sorted(by: { $0.key < $1.key }), id: \.key) { act, duration in
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Ato \(act)").font(.caption2).foregroundStyle(.secondary)
                        Text(formatTime(duration)).font(.caption.monospacedDigit())
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text("Total").font(.caption2).foregroundStyle(.secondary)
                    Text(formatTime(character.splitTimes.totalCampaignElapsed))
                        .font(.caption.monospacedDigit().weight(.medium))
                }
            }
        }
        .padding(12)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 10))
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let h = Int(seconds) / 3600
        let m = (Int(seconds) % 3600) / 60
        let s = Int(seconds) % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }
}
