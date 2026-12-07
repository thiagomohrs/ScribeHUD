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
        Text("Build Ativa: \(engine.activeBuild?.title ?? "Nenhuma")")
            .font(.headline)
        Text("Lv. \(engine.progress.currentLevel) · \(engine.progress.currentZone)")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        Text("Log: \(engine.logStatusText)")
            .font(.caption)
            .foregroundStyle(.tertiary)

        Divider()

        // Import
        Button("Vincular / Importar Build...") {
            appDelegate.openImportBuildWindow()
        }

        // Active Build Submenu
        Menu("Build Ativa") {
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
        Menu("Guias Ativos (\(engine.enabledGuides.count))") {
            ForEach(engine.availableGuides) { guide in
                Button {
                    engine.toggleGuide(id: guide.guideId)
                } label: {
                    let checked = engine.isGuideEnabled(guide.guideId)
                    Text("\(checked ? "☑" : "☐") [\(guide.category.displayName)] \(guide.title)")
                }
            }
        }

        Divider()

        // Overlay & Manual ToS-Compliant Actions
        Button(engine.isOverlayVisible ? "Ocultar Overlay" : "Mostrar Overlay") {
            engine.toggleOverlayVisibility()
        }
        Button(engine.isInteractive ? "Travar Click-Through (⌥G)" : "Modo Interativo (⌥G)") {
            engine.toggleInteractiveMode()
        }
        Button("Inspecionar Item Copiado (⌥I)") {
            engine.inspectClipboardItem()
        }
        Button("Escanear Tela / Bancada (⌥S)") {
            engine.triggerManualScreenScan()
        }

        Divider()

        // File & Library Actions
        Button("Abrir Pasta de Builds...") { engine.openBuildsFolder() }
        Button("Abrir Pasta de Guias...") { engine.openGuidesFolder() }
        Button("Recarregar Biblioteca") { engine.reloadLibrary() }
        Button("Selecionar Client.txt...") { engine.selectCustomLogFile() }
        Button("Resetar Progresso") { engine.resetProgress() }

        Divider()

        // Quit
        Button("Sair do ScribeHUD") {
            NSApp.terminate(nil)
        }
    }
}
