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

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        overlayController = OverlayWindowController(engine: engine)
        engine.startServices()
        overlayController?.showWindow(nil)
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
                    if engine.activeBuild?.buildId == build.buildId {
                        Label(build.title, systemImage: "checkmark")
                    } else {
                        Text(build.title)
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
                    Text("\(checked ? "☑" : "☐") [\(guide.category.displayName(in: engine.language))] \(guide.title)")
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

        // Overlay & Manual ToS-Compliant Actions
        Button(engine.isOverlayVisible ? engine.t(.menuHideOverlay) : engine.t(.menuShowOverlay)) {
            engine.toggleOverlayVisibility()
        }
        Button(engine.isInteractive ? engine.t(.menuLockClickThrough) : engine.t(.menuInteractive)) {
            engine.toggleInteractiveMode()
        }
        Button(engine.isCompactMode ? "Expandir Overlay (⌥M)" : "Modo Compacto (⌥M)") {
            engine.toggleCompactMode()
        }
        Button(engine.alwaysShowOverlay ? "☑ Sempre Visível (Ignorar Foco)" : "☐ Sempre Visível (Ignorar Foco)") {
            engine.toggleAlwaysShowOverlay()
        }
        Button(engine.t(.menuInspectItem)) {
            engine.inspectClipboardItem()
        }
        Button(engine.t(.menuScanScreen)) {
            engine.triggerManualScreenScan()
        }
        Button("Copiar Regex Loja (⌥R)") {
            engine.copyVendorRegex()
        }

        // Trade 2 Submenu
        Menu("Buscar Upgrade no Trade 2 →") {
            ForEach(TradeLinkGenerator.supportedSlots, id: \.slot) { entry in
                Button("\(entry.label) (até Lv. \(engine.progress.currentLevel))") {
                    engine.openTradeSearch(for: entry.slot)
                }
            }
        }

        Divider()

        // File & Library Actions
        Button(engine.t(.menuOpenBuilds)) { engine.openBuildsFolder() }
        Button(engine.t(.menuOpenGuides)) { engine.openGuidesFolder() }
        Button(engine.t(.menuReloadLibrary)) { engine.reloadLibrary() }
        Button(engine.t(.menuSelectClient)) { engine.selectCustomLogFile() }
        Button("Verificar Atualizações...") {
            Task { await engine.checkForUpdates(silent: false) }
        }
        Button(engine.t(.menuResetProgress)) { engine.resetProgress() }

        Divider()

        // Quit
        Button(engine.t(.menuQuit)) {
            NSApp.terminate(nil)
        }
    }
}
