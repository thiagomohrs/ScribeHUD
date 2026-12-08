import SwiftUI
import AppKit

// MARK: - App Entry

@main
struct ScribeHUDApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("ScribeHUD", systemImage: "scroll.fill") {
            MenuBarContent(engine: appDelegate.engine, appDelegate: appDelegate)
        }
    }
}

// MARK: - App Delegate

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let engine = GuideEngine()
    private var overlayController: OverlayWindowController?
    private var importWindow: NSWindow?
    private var onboardingWindow: NSWindow?
    private var splitHistoryWindow: NSWindow?
    private var rewardsWindow: NSWindow?
    private var anointWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        engine.applyDockPolicy()
        engine.onOpenOnboarding = { [weak self] in self?.openOnboardingWindow() }
        engine.onOpenImportBuild = { [weak self] in self?.openImportBuildWindow() }
        engine.onOpenPermanentRewards = { [weak self] in self?.openPermanentRewardsWindow() }
        engine.onOpenAnoints = { [weak self] in self?.openAnointCalculatorWindow() }
        engine.onOpenSplitHistory = { [weak self] in self?.openSplitHistoryWindow() }

        overlayController = OverlayWindowController(engine: engine)
        engine.startServices()
        engine.isInteractive = true
        NSApp.activate(ignoringOtherApps: true)
        overlayController?.showWindow(nil)
        if !engine.hasCompletedOnboarding { openOnboardingWindow() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        engine.isOverlayVisible = true
        engine.isInteractive = true
        NSApp.activate(ignoringOtherApps: true)
        overlayController?.showWindow(nil)
        return true
    }

    func openOnboardingWindow() {
        if let w = onboardingWindow { NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil); return }
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 540, height: 430), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "Assistente de Configuração — ScribeHUD"
        w.contentView = NSHostingView(rootView: OnboardingView(engine: engine, onComplete: { [weak self] in self?.onboardingWindow?.close() }))
        w.center(); w.isReleasedWhenClosed = false; onboardingWindow = w
        NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil)
    }

    func openSplitHistoryWindow() {
        if let w = splitHistoryWindow { NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil); return }
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 460, height: 360), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        w.title = "Histórico de Splits — ScribeHUD"
        w.contentView = NSHostingView(rootView: SplitHistoryView(engine: engine))
        w.center(); w.isReleasedWhenClosed = false; splitHistoryWindow = w
        NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil)
    }

    func openPermanentRewardsWindow() {
        if let w = rewardsWindow { NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil); return }
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 580, height: 520), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        w.title = "Recompensas Permanentes — ScribeHUD"
        w.contentView = NSHostingView(rootView: PermanentRewardsView(engine: engine))
        w.center(); w.isReleasedWhenClosed = false; rewardsWindow = w
        NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil)
    }

    func openAnointCalculatorWindow() {
        if let w = anointWindow { NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil); return }
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 560, height: 520), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        w.title = "Calculadora de Unções (Anoints) — ScribeHUD"
        w.contentView = NSHostingView(rootView: AnointView(engine: engine))
        w.center(); w.isReleasedWhenClosed = false; anointWindow = w
        NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil)
    }

    func openImportBuildWindow() {
        if let window = importWindow {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            return
        }

        let hostView = NSHostingView(rootView: ImportBuildView(
            engine: engine,
            onDismiss: { [weak self] in self?.importWindow?.close() }
        ))

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 420),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Importar Build"
        window.contentView = hostView
        window.center()
        window.isReleasedWhenClosed = false
        importWindow = window

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}

// MARK: - Menu Bar Content

struct MenuBarContent: View {
    @ObservedObject var engine: GuideEngine
    let appDelegate: AppDelegate

    var body: some View {
        // Status Header
        Text("\(engine.t(.menuActiveBuild)): \(engine.activeBuild?.title ?? engine.t(.noBuild))")
            .font(.headline)
        Text("Lv. \(engine.progress.currentLevel) · \(engine.progress.currentZone)")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        Text("Log: \(engine.logStatusText)")
            .font(.caption)
            .foregroundStyle(.tertiary)

        Divider()

        // Import
        Button(engine.t(.menuImportBuild)) {
            appDelegate.openImportBuildWindow()
        }

        // Active Build Submenu
        Menu(engine.t(.menuActiveBuild)) {
            ForEach(engine.availableBuilds) { build in
                Button {
                    engine.selectBuild(build)
                } label: {
                    let badge = build.versionBadge.map { " [\($0)]" } ?? ""
                    let warn = build.isCompatible(with: engine.targetGameVersion) ? "" : " ⚠️"
                    let label = "\(build.title)\(badge)\(warn)"
                    if engine.activeBuild?.buildId == build.buildId {
                        Label(label, systemImage: "checkmark")
                    } else {
                        Text(label)
                    }
                }
            }
        }

        // Active Guides Submenu
        Menu("\(engine.t(.menuActiveGuides)) (\(engine.enabledGuides.count))") {
            ForEach(engine.availableGuides) { guide in
                Button {
                    engine.toggleGuide(id: guide.guideId)
                } label: {
                    let checked = engine.isGuideEnabled(guide.guideId)
                    let badge = guide.versionBadge.map { " [\($0)]" } ?? ""
                    let warn = guide.isCompatible(with: engine.targetGameVersion) ? "" : " ⚠️"
                    Text("\(checked ? "☑" : "☐") [\(guide.category.displayName(in: engine.language))] \(guide.title)\(badge)\(warn)")
                }
            }
        }

        // Language Submenu (Top 10 PoE 2 Languages)
        Menu("\(engine.t(.menuLanguage)) (\(engine.language.rawValue))") {
            ForEach(AppLanguage.allCases) { lang in
                Button {
                    engine.setLanguage(lang)
                } label: {
                    if engine.language == lang {
                        Label(lang.displayName, systemImage: "checkmark")
                    } else {
                        Text(lang.displayName)
                    }
                }
            }
        }

        Divider()

        // Quick Endgame & Campaign Tools
        Button("Recompensas Permanentes...") { appDelegate.openPermanentRewardsWindow() }
        Button("Calculadora de Unções (Anoints)...") { appDelegate.openAnointCalculatorWindow() }
        Button("Copiar Regex Loja (⌥R)") { engine.copyVendorRegex() }
        Menu("Buscar Upgrade no Trade 2") {
            ForEach(TradeLinkGenerator.supportedSlots, id: \.slot) { entry in
                Button("\(entry.label) (até Lv. \(engine.progress.currentLevel))") { engine.openTradeSearch(for: entry.slot) }
            }
        }

        Divider()

        // Overlay & Manual Hotkeys
        Menu("Overlay & Atalhos") {
            Button(engine.isOverlayVisible ? "\(engine.t(.menuHideOverlay)) (⌥H)" : "\(engine.t(.menuShowOverlay)) (⌥H)") { engine.toggleOverlayVisibility() }
            Button(engine.isInteractive ? engine.t(.menuLockClickThrough) : engine.t(.menuInteractive)) { engine.toggleInteractiveMode() }
            Button(engine.isCompactMode ? "Expandir Overlay (⌥M)" : "Modo Compacto (⌥M)") { engine.toggleCompactMode() }
            Button(engine.showAreaLayout ? "Ocultar Croqui da Área (⌥L)" : "Mostrar Croqui da Área (⌥L)") { engine.toggleAreaLayout() }
            Button(engine.alwaysShowOverlay ? "☑ Sempre Visível (Ignorar Foco)" : "☐ Sempre Visível (Ignorar Foco)") { engine.toggleAlwaysShowOverlay() }
            Divider()
            Button(engine.t(.menuInspectItem)) { engine.inspectClipboardItem() }
            Button(engine.t(.menuScanScreen)) { engine.triggerManualScreenScan() }
        }

        // Character & Splits
        Menu("Personagem: \(engine.activeCharacterName)") {
            ForEach(engine.characters) { char in
                Button { engine.switchCharacter(named: char.name) } label: {
                    if char.name == engine.activeCharacterName {
                        Label("\(char.name) (Lv. \(char.currentLevel))", systemImage: "checkmark")
                    } else { Text("\(char.name) (Lv. \(char.currentLevel))") }
                }
            }
        }

        Menu("Cronômetro & Splits") {
            Button(engine.splitTimer.isRunning ? "Pausar Cronômetro" : "Retomar Cronômetro") { engine.splitTimer.toggle() }
            Button("Resetar Splits") { engine.splitTimer.reset(); engine.saveActiveCharacterProfile() }
            Divider()
            Button("Histórico de Splits...") { appDelegate.openSplitHistoryWindow() }
        }

        // Settings & Files
        Menu("Configurações & Arquivos") {
            Button(engine.showInDock ? "☑ Mostrar na Dock" : "☐ Mostrar na Dock") { engine.toggleShowInDock() }
            Menu("Versão do Jogo (PoE 2): v\(engine.targetGameVersion)") {
                ForEach(GameVersionCompatibility.selectableVersions, id: \.self) { ver in
                    Button { engine.setTargetGameVersion(ver) } label: {
                        if engine.targetGameVersion == ver {
                            Label("PoE 2 v\(ver)", systemImage: "checkmark")
                        } else {
                            Text("PoE 2 v\(ver)")
                        }
                    }
                }
            }
            Button("Assistente de Configuração...") { appDelegate.openOnboardingWindow() }
            Divider()
            Button(engine.t(.menuOpenBuilds)) { engine.openBuildsFolder() }
            Button(engine.t(.menuOpenGuides)) { engine.openGuidesFolder() }
            Button(engine.t(.menuReloadLibrary)) { engine.reloadLibrary() }
            Button(engine.t(.menuSelectClient)) { engine.selectCustomLogFile() }
            Divider()
            Button("Copiar Resumo em Markdown") { engine.copyProgressMarkdown() }
            Button("Exportar Pacote Completo (.json)...") { engine.exportProgressJSON() }
            Divider()
            Button("Verificar Atualizações...") { Task { await engine.checkForUpdates(silent: false) } }
            Button(engine.t(.menuResetProgress)) { engine.resetProgress() }
        }

        Divider()

        // Quit
        Button(engine.t(.menuQuit)) {
            NSApp.terminate(nil)
        }
    }
}
