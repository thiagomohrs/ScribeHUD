import AppKit
import Combine
import SwiftUI
import Carbon.HIToolbox

// MARK: - OverlayPanel

final class OverlayPanel: NSPanel {
    override var canBecomeKey: Bool { !ignoresMouseEvents }
}

// MARK: - Carbon HotKey C Callback

private func hotKeyEventHandler(
    _ callRef: EventHandlerCallRef?,
    _ event: EventRef?,
    _ userData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let event, let userData else { return OSStatus(eventNotHandledErr) }
    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &hotKeyID
    )
    guard status == noErr else { return status }

    let controller = Unmanaged<OverlayWindowController>.fromOpaque(userData).takeUnretainedValue()
    let id = hotKeyID.id
    Task { @MainActor in
        controller.handleHotKey(id: id)
    }
    return noErr
}

// MARK: - OverlayWindowController

@MainActor
final class OverlayWindowController: NSWindowController {

    private let engine: GuideEngine
    private var cancellables = Set<AnyCancellable>()
    private var hotKeyRefs: [EventHotKeyRef] = []
    private var eventHandlerRef: EventHandlerRef?

    private let hotKeySignature: OSType = 0x5348_5544 // "SHUD"
    private let frameKey = "ScribeHUD.OverlayFrame.v2"
    private let originKey = "ScribeHUD.OverlayOrigin"

    private var panel: OverlayPanel { window as! OverlayPanel }

    // MARK: - Init

    init(engine: GuideEngine) {
        self.engine = engine

        let p = OverlayPanel(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 540),
            styleMask: [.borderless, .nonactivatingPanel, .resizable],
            backing: .buffered,
            defer: false
        )
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.ignoresMouseEvents = true
        p.isMovableByWindowBackground = true
        p.minSize = NSSize(width: 300, height: 200)
        p.maxSize = NSSize(width: 720, height: 1000)

        super.init(window: p)

        let hosting = NSHostingView(rootView: OverlayView(engine: engine))
        hosting.sizingOptions = []
        p.contentView = hosting

        setupObservations()
        restoreOrigin()
        registerHotKey()

        NotificationCenter.default
            .publisher(for: NSWindow.didMoveNotification, object: p)
            .merge(with: NotificationCenter.default.publisher(for: NSWindow.didResizeNotification, object: p))
            .sink { [weak self] _ in self?.persistOrigin() }
            .store(in: &cancellables)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    // MARK: - Combine Observations

    private func setupObservations() {
        engine.$isInteractive
            .receive(on: RunLoop.main)
            .sink { [weak self] interactive in
                self?.panel.ignoresMouseEvents = !interactive
            }
            .store(in: &cancellables)

        engine.$isOverlayVisible
            .combineLatest(engine.$alwaysShowOverlay)
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _ in self?.refreshPanelVisibility() }
            .store(in: &cancellables)

        NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didActivateApplicationNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refreshPanelVisibility() }
            .store(in: &cancellables)
    }

    private func refreshPanelVisibility() {
        guard engine.isOverlayVisible else { panel.orderOut(nil); return }
        if engine.alwaysShowOverlay || isPoE2OrScribeFocused() {
            panel.orderFrontRegardless()
        } else {
            panel.orderOut(nil)
        }
    }

    private func isPoE2OrScribeFocused() -> Bool {
        guard let app = NSWorkspace.shared.frontmostApplication else { return true }
        let s = ((app.localizedName ?? "") + (app.bundleIdentifier ?? "")).lowercased()
        return s.contains("path of exile") || s.contains("pathofexile") || s.contains("scribehud")
    }

    // MARK: - Origin Persistence

    private func restoreOrigin() {
        if let savedRect = UserDefaults.standard.string(forKey: frameKey) {
            let rect = NSRectFromString(savedRect)
            if rect.width >= 300 && rect.height >= 200 {
                panel.setFrame(rect, display: true)
                return
            }
        }
        if let saved = UserDefaults.standard.string(forKey: originKey) {
            panel.setFrameOrigin(NSPointFromString(saved))
        } else if let screen = NSScreen.main {
            let x = screen.frame.maxX - panel.frame.width - 24
            let y = screen.frame.maxY - panel.frame.height - 48
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }
    }

    private func persistOrigin() {
        UserDefaults.standard.set(NSStringFromRect(panel.frame), forKey: frameKey)
        UserDefaults.standard.set(NSStringFromPoint(panel.frame.origin), forKey: originKey)
    }

    // MARK: - Global HotKeys (⌥G Interactive, ⌥I Inspect Item, ⌥S Scan OCR)

    func handleHotKey(id: UInt32) {
        switch id {
        case 1: engine.toggleInteractiveMode()
        case 2: engine.inspectClipboardItem()
        case 3: engine.triggerManualScreenScan()
        case 4: engine.copyVendorRegex()
        case 5: engine.toggleCompactMode()
        case 6: engine.toggleAreaLayout()
        case 7:
            engine.toggleOverlayVisibility()
            if engine.isOverlayVisible {
                NSApp.activate(ignoringOtherApps: true)
                panel.orderFrontRegardless()
            }
        default: break
        }
    }

    private func registerHotKey() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in hotKeyEventHandler(nil, event, userData) },
            1, &eventType, selfPtr, &eventHandlerRef
        )

        let bindings: [(UInt32, Int)] = [
            (1, kVK_ANSI_G), (2, kVK_ANSI_I), (3, kVK_ANSI_S), (4, kVK_ANSI_R), (5, kVK_ANSI_M), (6, kVK_ANSI_L), (7, kVK_ANSI_H)
        ]
        for (id, keyCode) in bindings {
            var ref: EventHotKeyRef?
            let hkID = EventHotKeyID(signature: hotKeySignature, id: id)
            if RegisterEventHotKey(UInt32(keyCode), UInt32(optionKey), hkID, GetApplicationEventTarget(), 0, &ref) == noErr, let ref {
                hotKeyRefs.append(ref)
            }
        }
    }

    func unregisterHotKey() {
        hotKeyRefs.forEach { UnregisterEventHotKey($0) }
        hotKeyRefs.removeAll()
        if let handler = eventHandlerRef { RemoveEventHandler(handler); eventHandlerRef = nil }
    }

    deinit {
        hotKeyRefs.forEach { UnregisterEventHotKey($0) }
        if let handler = eventHandlerRef { RemoveEventHandler(handler) }
    }
}
