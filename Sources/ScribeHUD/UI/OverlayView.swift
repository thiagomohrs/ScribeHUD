import SwiftUI
import AppKit

private struct WindowDragHandle: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { DragNSView() }
    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class DragNSView: NSView {
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
        override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
    }
}

struct OverlayView: View {
    @ObservedObject var engine: GuideEngine

    var body: some View {
        VStack(spacing: 0) {
            if let toast = engine.toastMessage {
                Text(toast)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .frame(maxWidth: .infinity)
                    .background(Color.orange)
            }
            if engine.isCompactMode {
                compactBossView
                    .background(WindowDragHandle())
            } else {
                headerBar
                    .background(WindowDragHandle())
                contextStrip
                    .background(WindowDragHandle())
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                if engine.isActiveBuildIncompatible || !engine.incompatibleActiveGuides.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 9.5))
                            .foregroundStyle(.yellow)
                        Text("Build/Guia ativo não listado para PoE 2 v\(engine.targetGameVersion)")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(.yellow)
                            .lineLimit(1)
                        Spacer()
                    }
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(Color.yellow.opacity(0.12))
                }
                if let death = engine.deathReport {
                    Divider().overlay(Color.white.opacity(0.08))
                    deathAnalysisCard(death)
                }
                if let item = engine.itemBanner {
                    Divider().overlay(Color.white.opacity(0.08))
                    itemBanner(item)
                }
                if let waystone = engine.waystoneBanner {
                    Divider().overlay(Color.white.opacity(0.08))
                    WaystoneCardView(result: waystone, isInteractive: engine.isInteractive) {
                        engine.dismissWaystoneBanner()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }
                if let upcomingBoss = engine.upcomingBossCard {
                    Divider().overlay(Color.white.opacity(0.08))
                    upcomingBossBanner(upcomingBoss)
                }
                if let card = engine.activeCard {
                    Divider().overlay(Color.white.opacity(0.08))
                    activeCard(card)
                }
                    }
                }
                if engine.isVendorOpenDetected || (engine.activeCard?.contextTags.contains("town_vendor") == true) || (engine.activeCard?.vendorRegex != nil) {
                    vendorQuickCopyBar
                }
                if engine.isInteractive {
                    Divider().overlay(Color.white.opacity(0.08))
                    interactiveFooter
                }
            }
        }
        .frame(minWidth: 300, maxWidth: .infinity, minHeight: 160, maxHeight: .infinity, alignment: .top)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.white.opacity(0.1), lineWidth: 0.5))
        .preferredColorScheme(.dark)
        .shadow(color: .black.opacity(0.5), radius: 20, y: 8)
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(spacing: 6) {
            levelPill
            Text(engine.progress.currentZone)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer(minLength: 4)

            Text("\(engine.splitTimer.currentAct) · \(SplitTimerManager.formatDuration(engine.splitTimer.currentActElapsed))")
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.55))

            modeBadge

            if engine.isInteractive {
                Button { engine.toggleAreaLayout() } label: {
                    Image(systemName: engine.showAreaLayout ? "map.fill" : "map")
                        .font(.system(size: 10))
                        .foregroundStyle(engine.showAreaLayout ? .cyan : .white.opacity(0.75))
                }
                .buttonStyle(.plain)
                .help("Croqui da Área (⌥L)")

                Button { engine.toggleCompactMode() } label: {
                    Image(systemName: "rectangle.compress.vertical")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.75))
                }
                .buttonStyle(.plain)
                .help("Modo Compacto (⌥M)")

                Menu {
                    Button("Assistente de Configuração...") { engine.onOpenOnboarding?() }
                    Button("Vincular / Importar Build...") { engine.onOpenImportBuild?() }
                    Divider()
                    Button("Recompensas Permanentes...") { engine.onOpenPermanentRewards?() }
                    Button("Calculadora de Unções (Anoints)...") { engine.onOpenAnoints?() }
                    Button("Histórico de Splits...") { engine.onOpenSplitHistory?() }
                    Divider()
                    Button("Travar Click-Through (⌥G)") { engine.toggleInteractiveMode() }
                    Button(engine.alwaysShowOverlay ? "☑ Sempre Visível (Sobre Todos Apps)" : "☐ Sempre Visível (Sobre Todos Apps)") {
                        engine.toggleAlwaysShowOverlay()
                    }
                    Button(engine.showInDock ? "☑ Mostrar na Dock" : "☐ Mostrar na Dock") {
                        engine.toggleShowInDock()
                    }
                    Divider()
                    Button("Sair do ScribeHUD") { NSApp.terminate(nil) }
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.8))
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Configurações e Ferramentas")

                Button { engine.toggleOverlayVisibility() } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.65))
                }
                .buttonStyle(.plain)
                .help("Minimizar / Ocultar Overlay (⌥H)")
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 6)
    }

    private var levelPill: some View {
        Text("Lv. \(engine.progress.currentLevel)")
            .font(.system(size: 10, weight: .semibold, design: .monospaced))
            .foregroundStyle(.white.opacity(0.9))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Capsule().fill(Color.blue.opacity(0.35)))
    }

    private var zoneLabel: some View {
        Text(engine.progress.currentZone)
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(.white.opacity(0.6))
            .lineLimit(1)
            .truncationMode(.tail)
            .frame(maxWidth: 100, alignment: .trailing)
    }

    private var modeBadge: some View {
        let isInteractive = engine.isInteractive
        return HStack(spacing: 4) {
            Image(systemName: isInteractive ? "hand.tap.fill" : "lock.fill")
                .font(.system(size: 8))
            Text(isInteractive ? engine.t(.interactiveMode) : engine.t(.lockedMode))
                .font(.system(size: 9, weight: .semibold))
        }
        .foregroundStyle(isInteractive ? .orange : .gray)
        .lineLimit(1)
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 7)
        .padding(.vertical, 2)
        .background(Capsule().fill(isInteractive ? Color.orange.opacity(0.2) : Color.gray.opacity(0.15)))
    }

    // MARK: - Context Strip (Build + Guides count)

    private var contextStrip: some View {
        HStack(spacing: 6) {
            Image(systemName: "hammer.fill")
                .font(.system(size: 9))
                .foregroundStyle(.green.opacity(0.85))
            Text(engine.activeBuild?.title ?? engine.t(.noBuild))
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)

            if let url = engine.activeBuild?.source?.externalURL,
               let validURL = URL(string: url),
               engine.isInteractive {
                Button("↗") { NSWorkspace.shared.open(validURL) }
                    .font(.system(size: 9, weight: .bold))
                    .buttonStyle(.plain)
                    .foregroundStyle(.cyan)
                    .help(engine.t(.openGuide))
            }

            Spacer()

            Text("\(engine.enabledGuides.count) \(engine.enabledGuides.count == 1 ? "guia" : "guias")")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private var guideChips: some View {
        HStack(spacing: 4) {
            ForEach(Array(engine.enabledGuides.prefix(3))) { guide in
                Text(guide.category.displayName(in: engine.language))
                    .font(.system(size: 8, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.white.opacity(0.06)))
            }
            if engine.enabledGuides.count > 3 {
                Text("+\(engine.enabledGuides.count - 3)")
                    .font(.system(size: 8, weight: .medium))
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
    }

    // MARK: - Item Banner

    private func itemBanner(_ item: ItemEvaluationResult) -> some View {
        HStack(spacing: 10) {
            gradeBadge(item.grade)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.itemName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(item.itemClass)
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.5))
                    Text(String(format: "Score: %.1f", item.score))
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            Spacer()
            ForEach(Array(item.matchedStats.prefix(3).enumerated()), id: \.offset) { _, stat in
                Text(stat.statName)
                    .font(.system(size: 8, weight: .medium))
                    .foregroundStyle(.green.opacity(0.8))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.green.opacity(0.1)))
            }
            if engine.isInteractive {
                Button {
                    engine.dismissItemBanner()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.yellow.opacity(0.04))
    }

    private func gradeBadge(_ grade: String) -> some View {
        let color: Color = switch grade.lowercased() {
        case "s", "ss", "sss": .red
        case "a": .orange
        case "b": .yellow
        case "c": .green
        default: .gray
        }
        return Text(grade.uppercased())
            .font(.system(size: 10, weight: .black, design: .monospaced))
            .foregroundStyle(color)
            .frame(width: 28, height: 28)
            .background(RoundedRectangle(cornerRadius: 6).fill(color.opacity(0.15)))
    }

    // MARK: - Active Card

    private func activeCard(_ card: ComposedOverlayCard) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(card.title)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(2)

            if let summary = card.summary, !summary.isEmpty {
                Text(summary)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(3)
            }

            if let prep = card.bossPrep {
                bossPrepBlock(prep)
            }

            // High-Visibility Navigation Block
            if let nav = card.navigation {
                navigationBlock(nav)
                if engine.showAreaLayout && (nav.layoutPattern != nil || !(nav.layoutMarkers ?? []).isEmpty) {
                    AreaLayoutView(navigation: nav, zoneTitle: card.title)
                }
            }

            // General Tips
            if !card.generalTips.isEmpty {
                tipsSection(triggerId: card.triggerId, title: engine.t(.generalTips), tips: card.generalTips)
            }

            // Build Override
            if !card.buildOverrideTips.isEmpty || card.gemMilestone != nil {
                buildOverrideSection(card)
            }

            // Coop Tip
            if let coop = card.coopTip, !coop.isEmpty {
                coopRow(coop)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func navigationBlock(_ nav: NavigationHint) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Label(nav.direction, systemImage: "location.north.fill")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(Color.cyan))

                if let badge = navigationPriorityBadge(nav.priority) {
                    Text(badge.label)
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(badge.fg)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Capsule().fill(badge.bg))
                }
                Spacer()
            }
            Text(nav.landmarkTell)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.cyan.opacity(0.10))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.cyan.opacity(0.35), lineWidth: 1))
        )
    }

    private func navigationPriorityBadge(_ priority: String?) -> (label: String, fg: Color, bg: Color)? {
        switch priority {
        case "optional_spirit": return (engine.t(.badgeSpirit), .black, .orange)
        case "optional_passive": return (engine.t(.badgePassives), .black, .yellow)
        case "optional_resistance": return (engine.t(.badgeResistance), .white, .purple)
        default: return nil
        }
    }

    private func categoryBadge(_ category: String) -> some View {
        Text(category)
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(.blue)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(Color.blue.opacity(0.15)))
    }

    private func triggerTypeBadge(_ type: String) -> some View {
        Text(type)
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(.purple)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(Color.purple.opacity(0.12)))
    }

    private func tipsSection(triggerId: String, title: String, tips: [String]) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.5))
                .textCase(.uppercase)

            ForEach(Array(tips.enumerated()), id: \.offset) { index, tip in
                tipRow(triggerId: triggerId, index: index, text: tip)
            }
        }
    }

    private func tipRow(triggerId: String, index: Int, text: String) -> some View {
        let completed = engine.isTipCompleted(triggerId: triggerId, tipIndex: index)
        return HStack(spacing: 6) {
            Image(systemName: completed ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 11))
                .foregroundStyle(completed ? .green : .white.opacity(0.3))
            Text(text)
                .font(.system(size: 10))
                .foregroundStyle(completed ? .white.opacity(0.4) : .white.opacity(0.85))
                .strikethrough(completed, color: .white.opacity(0.3))
                .lineLimit(2)
            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if engine.isInteractive {
                engine.toggleTipCompleted(triggerId: triggerId, tipIndex: index)
            }
        }
    }

    private func buildOverrideSection(_ card: ComposedOverlayCard) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: "sparkles")
                    .font(.system(size: 9))
                    .foregroundStyle(.yellow)
                Text("Dica da sua Build")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.yellow.opacity(0.9))
            }

            if let milestone = card.gemMilestone {
                HStack(spacing: 4) {
                    ForEach(milestone.gems, id: \.self) { gem in
                        Text(gem)
                            .font(.system(size: 8, weight: .medium, design: .monospaced))
                            .foregroundStyle(.yellow.opacity(0.85))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.yellow.opacity(0.1)))
                    }
                }
                if let note = milestone.ascendancyNote, !note.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 8))
                            .foregroundStyle(.orange)
                        Text(note)
                            .font(.system(size: 9))
                            .foregroundStyle(.orange.opacity(0.85))
                            .lineLimit(2)
                    }
                }
            }

            ForEach(Array(card.buildOverrideTips.enumerated()), id: \.offset) { _, tip in
                HStack(spacing: 5) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.yellow.opacity(0.5))
                    Text(tip)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.8))
                        .lineLimit(2)
                }
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.yellow.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.yellow.opacity(0.15), lineWidth: 0.5))
    }

    private func vendorRegexRow(_ regex: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "text.badge.plus")
                .font(.system(size: 9))
                .foregroundStyle(.white.opacity(0.4))
            Text(regex)
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer()
            if engine.isInteractive {
                Button("Copiar") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(regex, forType: .string)
                }
                .font(.system(size: 9, weight: .medium))
                .buttonStyle(.plain)
                .foregroundStyle(.cyan)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.04)))
    }

    private func coopRow(_ tip: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "person.2.fill")
                .font(.system(size: 10))
                .foregroundStyle(.cyan)
            Text(tip)
                .font(.system(size: 10))
                .foregroundStyle(.cyan.opacity(0.85))
                .lineLimit(2)
            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color.cyan.opacity(0.06)))
    }

    // MARK: - Footer

    private var interactiveFooter: some View {
        HStack(spacing: 12) {
            Button {
                engine.previousTrigger()
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 9, weight: .bold))
                    Text(engine.t(.previous))
                        .font(.system(size: 10, weight: .medium))
                }
                .foregroundStyle(.white.opacity(0.7))
            }
            .buttonStyle(.plain)

            Spacer()

            Text("\(engine.activeTriggerDisplayIndex)/\(engine.totalTriggersCount)")
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.5))

            Spacer()

            Button {
                engine.nextTrigger()
            } label: {
                HStack(spacing: 3) {
                    Text(engine.t(.next))
                        .font(.system(size: 10, weight: .medium))
                    Image(systemName: "arrow.right")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundStyle(.white.opacity(0.7))
            }
            .buttonStyle(.plain)

            Divider().frame(height: 14).overlay(Color.white.opacity(0.1))

            Button {
                engine.markActiveTriggerCompleted()
            } label: {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 13))
                    .foregroundStyle(.green.opacity(0.8))
            }
            .buttonStyle(.plain)

            Button {
                engine.inspectClipboardItem()
            } label: {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 13))
                    .foregroundStyle(.orange.opacity(0.85))
            }
            .buttonStyle(.plain)
            .help("Inspecionar item copiado (⌥I)")

            Button {
                engine.triggerManualScreenScan()
            } label: {
                Image(systemName: "eye")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .buttonStyle(.plain)
            .help("Escanear tela / bancada (⌥S)")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    // MARK: - Phase 3: Compact Boss View & Vendor Copy

    private var compactBossView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                levelPill
                Text(engine.activeCard?.title ?? engine.progress.currentZone)
                    .font(.system(size: 11, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                Spacer()
                Button { engine.toggleCompactMode() } label: {
                    Text("⌥M").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(.orange)
                }.buttonStyle(.plain)
            }
            if let nav = engine.activeCard?.navigation {
                Text("🧭 \(nav.direction) — \(nav.landmarkTell)")
                    .font(.system(size: 9.5, weight: .medium)).foregroundStyle(.cyan).lineLimit(2)
            }
            let bossLines = ((engine.activeCard?.generalTips ?? []) + (engine.activeCard?.buildOverrideTips ?? [])).prefix(2)
            ForEach(Array(bossLines.enumerated()), id: \.offset) { _, tip in
                Text("• \(tip)").font(.system(size: 10)).foregroundStyle(.white.opacity(0.9)).lineLimit(2)
            }
        }
        .padding(10)
    }

    private func deathAnalysisCard(_ report: DeathAnalysisReport) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Análise Pós-Morte (\(report.zone))", systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 11, weight: .bold)).foregroundStyle(.red)
                Spacer()
                Button { engine.dismissDeathReport() } label: {
                    Image(systemName: "xmark").font(.system(size: 9)).foregroundStyle(.white.opacity(0.6))
                }.buttonStyle(.plain)
            }
            if let advice = report.recapAdvice {
                Text("Dano Fatal: \(advice.damageType) — \(advice.explanation)")
                    .font(.system(size: 10, weight: .semibold)).foregroundStyle(.orange)
                ForEach(advice.mitigationTips.prefix(2), id: \.self) { tip in
                    Text("• \(tip)").font(.system(size: 9.5)).foregroundStyle(.white.opacity(0.85))
                }
            } else {
                Text("Abra o Death Recap no jogo e pressione ⌥S para diagnosticar o dano fatal.")
                    .font(.system(size: 9.5)).foregroundStyle(.white.opacity(0.75))
            }
            ForEach(report.weakSlots.prefix(3)) { weak in
                HStack(spacing: 6) {
                    Text("⚠️ \(weak.reason)").font(.system(size: 9.5)).foregroundStyle(.yellow).lineLimit(2)
                    Spacer()
                    Button("Trade 2") { engine.openTradeSearch(for: weak.slot) }
                        .font(.system(size: 9, weight: .bold)).foregroundStyle(.black)
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill(Color.orange)).buttonStyle(.plain)
                }
            }
        }
        .padding(10)
        .background(Color.red.opacity(0.12))
    }

    private func upcomingBossBanner(_ boss: ComposedOverlayCard) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Label("PRÓXIMO CHEFE — PREPARE-SE", systemImage: "flame.fill")
                    .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                    .foregroundStyle(.orange)
                Spacer()
                if engine.isInteractive {
                    Button("Ver Guia") { engine.openUpcomingBossGuide() }
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 7).padding(.vertical, 2)
                        .background(Capsule().fill(Color.orange))
                        .buttonStyle(.plain)
                    Button { engine.dismissUpcomingBossCard() } label: {
                        Image(systemName: "xmark").font(.system(size: 9)).foregroundStyle(.white.opacity(0.6))
                    }
                    .buttonStyle(.plain)
                }
            }
            Text(boss.title)
                .font(.system(size: 11.5, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
            if let summary = boss.summary, !summary.isEmpty {
                Text(summary)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(2)
            }
            if let prep = boss.bossPrep {
                bossPrepBlock(prep)
            } else if let firstTip = boss.generalTips.first {
                Text("• \(firstTip)")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.yellow.opacity(0.95))
                    .lineLimit(2)
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
    }

    private func bossPrepBlock(_ prep: BossPrepProfile) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if !prep.damageTypes.isEmpty {
                    Text("🛡️ \(prep.damageTypes.joined(separator: "/"))")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.cyan)
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(Capsule().fill(Color.cyan.opacity(0.14)))
                }
                if !prep.resistantTo.isEmpty {
                    Text("🚫 Res: \(prep.resistantTo.joined(separator: "/"))")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.red)
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(Capsule().fill(Color.red.opacity(0.16)))
                }
                if !prep.weakTo.isEmpty {
                    Text("⚡ Fraco: \(prep.weakTo.joined(separator: "/"))")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.green)
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(Capsule().fill(Color.green.opacity(0.16)))
                }
            }
            ForEach(Array(prep.recommendedSwaps.prefix(2).enumerated()), id: \.offset) { _, swap in
                Text("🔄 \(swap)")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.yellow.opacity(0.95))
                    .lineLimit(2)
            }
        }
    }

    private var vendorQuickCopyBar: some View {
        let info = engine.activeBuild?.resolvedVendorRegexInfo(forLevel: engine.progress.currentLevel)
        let preview = info?.regex ?? engine.activeCard?.vendorRegex ?? ""
        return HStack(spacing: 8) {
            Button { engine.copyVendorRegex() } label: {
                Label("Regex Loja (⌥R)", systemImage: "doc.on.clipboard")
                    .font(.system(size: 10, weight: .bold)).foregroundStyle(.orange)
            }.buttonStyle(.plain)
            if !preview.isEmpty {
                Text(preview)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer()
        }
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(Color.orange.opacity(0.08))
    }

    private var splitStatusStrip: some View {
        HStack(spacing: 6) {
            Image(systemName: engine.splitTimer.isRunning ? "timer" : "pause.circle")
                .font(.system(size: 9))
                .foregroundStyle(engine.splitTimer.isRunning ? .green : .white.opacity(0.45))
            Text(engine.activeCharacterName)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.75))
                .lineLimit(1)
            Spacer()
            Text(engine.splitTimer.compactSummary)
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.65))
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }
}
