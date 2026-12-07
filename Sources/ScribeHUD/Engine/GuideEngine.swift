import AppKit
import Combine
import SwiftUI

@MainActor
final class GuideEngine: ObservableObject {

    // MARK: - Published State

    @Published var availableBuilds: [BuildProfile] = []
    @Published var activeBuild: BuildProfile? = nil
    @Published var availableGuides: [GuideModule] = []
    @Published var enabledGuideIds: Set<String> = []
    @Published var progress: ProgressState = .init()
    @Published var activeTriggerIndex: Int = 0
    @Published var isInteractive: Bool = false
    @Published var isOverlayVisible: Bool = true
    @Published var itemBanner: ItemEvaluationResult? = nil
    @Published var logFilePath: String? = nil
    @Published var logStatusText: String = "Aguardando Client.txt"
    @Published var isWatchingLog: Bool = false
    @Published var isScreenScannerEnabled: Bool = true
    @Published var lastStatusMessage: String? = nil
    @Published var language: AppLanguage = .systemDefault

    // MARK: - Private Services

    private let logWatcher = LogWatcher()
    private let itemInspector = ItemInspector()
    private let screenScanner = ScreenScanner()
    private let store: GuideProgressStore
    private var bannerDismissTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Computed Properties

    var enabledGuides: [GuideModule] {
        availableGuides.filter { enabledGuideIds.contains($0.id) }
    }

    var allActiveEntries: [(guide: GuideModule, trigger: GuideTrigger)] {
        enabledGuides.flatMap { guide in
            guide.triggers.map { (guide: guide, trigger: $0) }
        }
    }

    var activeCard: ComposedOverlayCard? {
        let entries = allActiveEntries
        guard activeTriggerIndex >= 0, activeTriggerIndex < entries.count else { return nil }
        let entry = entries[activeTriggerIndex]
        return Self.composeCard(
            trigger: entry.trigger,
            sourceGuide: entry.guide,
            activeBuild: activeBuild,
            currentLevel: progress.currentLevel
        )
    }

    var activeTriggerDisplayIndex: Int {
        max(0, activeTriggerIndex)
    }

    var totalTriggersCount: Int {
        allActiveEntries.count
    }

    // MARK: - Static Card Composition

    static func composeCard(
        trigger: GuideTrigger,
        sourceGuide: GuideModule?,
        activeBuild: BuildProfile?,
        currentLevel: Int
    ) -> ComposedOverlayCard {

        let tags = trigger.contextTags

        // Build override tips: match context tags against situational overrides
        var buildOverrideTips: [String] = []
        if let overrides = activeBuild?.situationalOverrides {
            for tag in tags {
                if let tips = overrides[tag] {
                    buildOverrideTips.append(contentsOf: tips)
                }
            }
        }

        // Gem progression milestone on .levelUp
        var gemMilestone: GemProgressionStep? = nil
        if trigger.type == .levelUp, let gemProgression = activeBuild?.gemProgression {
            let targetLevel = trigger.level ?? currentLevel
            gemMilestone = gemProgression
                .filter { $0.level <= targetLevel }
                .max { $0.level < $1.level }
        }

        // Vendor regex fallback
        var vendorRegex: String? = trigger.vendorRegex
        if vendorRegex == nil, tags.contains("town_vendor") {
            vendorRegex = activeBuild?.vendorRegex
        }

        // Coop synergy tip
        let coopTip = trigger.coopTip ?? (tags.contains("coop_synergy") ? activeBuild?.situationalOverrides["coop_synergy"]?.first : nil)

        return ComposedOverlayCard(
            triggerId: trigger.id,
            sourceGuideTitle: sourceGuide?.title,
            sourceCategory: sourceGuide?.category,
            triggerType: trigger.type,
            title: trigger.title,
            summary: trigger.summary,
            generalTips: trigger.tips ?? [],
            buildOverrideTips: buildOverrideTips,
            gemMilestone: gemMilestone,
            vendorRegex: vendorRegex,
            coopTip: coopTip,
            contextTags: tags,
            navigation: trigger.navigation
        )
    }

    // MARK: - Init

    init(store: GuideProgressStore = GuideProgressStore(), loadDiskData: Bool = true) {
        self.store = store
        self.progress = store.state
        self.language = store.state.language ?? .systemDefault
        self.screenScanner.recognitionLanguages = self.language.ocrLanguages
        if loadDiskData {
            try? ScribeStorage.ensureDirectories()
            self.availableBuilds = ScribeStorage.loadAllBuilds()
            self.availableGuides = ScribeStorage.loadAllGuides()
            if let savedBuildId = progress.activeBuildId {
                self.activeBuild = availableBuilds.first { $0.id == savedBuildId } ?? availableBuilds.first
            } else {
                self.activeBuild = availableBuilds.first
            }
            if !progress.enabledGuideIds.isEmpty {
                self.enabledGuideIds = progress.enabledGuideIds
            } else {
                self.enabledGuideIds = Set(availableGuides.map(\.id))
            }
        }
    }

    // MARK: - Service Lifecycle

    func startServices() {
        logWatcher.onEvent = { [weak self] event in
            Task { @MainActor in self?.handleLogEvent(event) }
        }
        logWatcher.onStatusChange = { [weak self] status, watching in
            Task { @MainActor in
                self?.logStatusText = status
                self?.isWatchingLog = watching
            }
        }
        itemInspector.weightsProvider = { [weak self] in
            self?.activeBuild?.buildWeights ?? [:]
        }
        itemInspector.onItemEvaluated = { [weak self] result in
            Task { @MainActor in self?.handleItemEvaluation(result) }
        }
        screenScanner.triggersProvider = { [weak self] in
            self?.allActiveEntries.map(\.trigger).filter { $0.type == .screenOCR } ?? []
        }
        screenScanner.onTriggersMatched = { [weak self] triggers in
            Task { @MainActor in self?.handleOCRMatches(triggers) }
        }
        itemInspector.onNoItemFound = { [weak self] in
            Task { @MainActor in
                self?.lastStatusMessage = "Copie um item no jogo (Cmd+C) e pressione ⌥I"
            }
        }
        if let url = LogWatcher.detectDefaultLogPath(customPath: progress.customLogPath) {
            logFilePath = url.path
            logWatcher.start(url: url)
        }
    }

    func stopServices() {
        logWatcher.stop()
        bannerDismissTask?.cancel()
        bannerDismissTask = nil
        isWatchingLog = false
    }

    func inspectClipboardItem() {
        _ = itemInspector.inspectClipboardOnce()
    }

    // MARK: - UI Toggles

    func toggleInteractiveMode() {
        isInteractive.toggle()
    }

    func toggleOverlayVisibility() {
        isOverlayVisible.toggle()
    }

    func setLanguage(_ newLanguage: AppLanguage) {
        language = newLanguage
        progress.language = newLanguage
        screenScanner.recognitionLanguages = newLanguage.ocrLanguages
        store.state = progress
    }

    func t(_ key: L10nKey) -> String {
        L10n.t(key, language)
    }

    // MARK: - Navigation

    func nextTrigger() {
        guard activeTriggerIndex < totalTriggersCount - 1 else { return }
        activeTriggerIndex += 1
    }

    func previousTrigger() {
        guard activeTriggerIndex > 0 else { return }
        activeTriggerIndex -= 1
    }

    // MARK: - Build Management

    func selectBuild(_ build: BuildProfile) {
        activeBuild = build
        progress.activeBuildId = build.id
        store.state = progress
        lastStatusMessage = "Build selecionada: \(build.title)"
    }

    func saveAndActivateBuild(_ build: BuildProfile) throws {
        _ = try ScribeStorage.saveBuild(build)
        availableBuilds.removeAll { $0.id == build.id }
        availableBuilds.append(build)
        selectBuild(build)
    }

    // MARK: - Guide Toggles

    func toggleGuide(id: String) {
        if enabledGuideIds.contains(id) {
            enabledGuideIds.remove(id)
        } else {
            enabledGuideIds.insert(id)
        }
        progress.enabledGuideIds = enabledGuideIds
        store.state = progress
        activeTriggerIndex = 0
    }

    func isGuideEnabled(_ id: String) -> Bool {
        enabledGuideIds.contains(id)
    }

    func reloadLibrary() {
        availableBuilds = ScribeStorage.loadAllBuilds()
        availableGuides = ScribeStorage.loadAllGuides()
        lastStatusMessage = "Biblioteca recarregada"
    }

    // MARK: - Progress Tracking

    func isTipCompleted(triggerId: String, tipIndex: Int) -> Bool {
        progress.completedTipKeys.contains(progress.tipKey(triggerId: triggerId, tipIndex: tipIndex))
    }

    func toggleTipCompleted(triggerId: String, tipIndex: Int) {
        let key = progress.tipKey(triggerId: triggerId, tipIndex: tipIndex)
        if progress.completedTipKeys.contains(key) {
            progress.completedTipKeys.remove(key)
        } else {
            progress.completedTipKeys.insert(key)
        }
        store.state = progress
    }

    func markActiveTriggerCompleted() {
        guard let card = activeCard else { return }
        for i in 0..<card.generalTips.count {
            if !isTipCompleted(triggerId: card.triggerId, tipIndex: i) {
                toggleTipCompleted(triggerId: card.triggerId, tipIndex: i)
            }
        }
        progress.completedTriggerIds.insert(card.triggerId)
        store.state = progress
        nextTrigger()
    }

    // MARK: - Log Handling

    func handleLogEvent(_ event: LogEvent) {
        let entries = allActiveEntries
        switch event {
        case .levelUp(let level, _):
            progress.currentLevel = level
            store.state = progress
            if let matchIdx = entries.enumerated()
                .filter({ $0.element.trigger.type == .levelUp && ($0.element.trigger.level ?? Int.max) <= level })
                .max(by: { ($0.element.trigger.level ?? 0) < ($1.element.trigger.level ?? 0) })?.offset {
                activeTriggerIndex = matchIdx
            }
            lastStatusMessage = "Level Up: Nível \(level)"
        case .zoneEntered(let zone):
            progress.currentZone = zone
            store.state = progress
            if let matchIdx = entries.firstIndex(where: { entry in
                (entry.trigger.type == .zoneEnter || entry.trigger.type == .bossEncounter) &&
                (entry.trigger.zonePattern.map { zone.localizedCaseInsensitiveContains($0) } ?? false)
            }) {
                activeTriggerIndex = matchIdx
            }
            lastStatusMessage = "Zona: \(zone)"
        }
    }

    func handleItemEvaluation(_ result: ItemEvaluationResult) {
        itemBanner = result
        bannerDismissTask?.cancel()
        bannerDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            guard !Task.isCancelled else { return }
            self?.dismissItemBanner()
        }
    }

    func dismissItemBanner() {
        bannerDismissTask?.cancel()
        bannerDismissTask = nil
        itemBanner = nil
    }

    // MARK: - Screen Scanner

    func handleOCRMatches(_ triggers: [GuideTrigger]) {
        guard !triggers.isEmpty else { return }
        let entries = allActiveEntries
        for (index, entry) in entries.enumerated() {
            if triggers.contains(where: { $0.id == entry.trigger.id }) {
                activeTriggerIndex = index
                lastStatusMessage = "OCR match: \(entry.trigger.title)"
                return
            }
        }
    }

    func triggerManualScreenScan() {
        screenScanner.scanNow(ignoreFocus: true)
        lastStatusMessage = "OCR manual disparado (⌥S)"
    }

    // MARK: - File Operations

    func selectCustomLogFile() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.plainText]
        panel.message = "Selecione o arquivo Client.txt"
        if panel.runModal() == .OK, let url = panel.url {
            logFilePath = url.path
            progress.customLogPath = url.path
            store.state = progress
            logWatcher.stop()
            logWatcher.start(url: url)
            isWatchingLog = true
            logStatusText = url.lastPathComponent
        }
    }

    func openBuildsFolder() {
        try? ScribeStorage.ensureDirectories()
        NSWorkspace.shared.open(ScribeStorage.buildsDirectory)
    }

    func openGuidesFolder() {
        try? ScribeStorage.ensureDirectories()
        NSWorkspace.shared.open(ScribeStorage.guidesDirectory)
    }

    // MARK: - Reset

    func resetProgress() {
        progress = ProgressState()
        activeTriggerIndex = 0
        store.state = progress
        lastStatusMessage = "Progresso resetado"
    }
}
