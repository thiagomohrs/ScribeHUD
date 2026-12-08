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
    @Published var isCompactMode: Bool = false
    @Published var alwaysShowOverlay: Bool = false
    @Published var deathReport: DeathAnalysisReport? = nil
    @Published var isVendorOpenDetected: Bool = false
    @Published var toastMessage: String? = nil
    @Published var tradeLeague: String = TradeLinkGenerator.defaultLeague
    @Published var availableUpdate: UpdateInfo? = nil
    @Published var characters: [CharacterProfile] = []
    @Published var activeCharacterName: String = "Personagem Padrão"
    @Published var hasCompletedOnboarding: Bool = false
    @Published var showAreaLayout: Bool = false
    @Published var waystoneBanner: WaystoneEvaluationResult? = nil
    @Published var permanentRewards: [PermanentReward] = []
    @Published var completedRewardIds: Set<String> = []
    @Published var anointRecipes: [AnointRecipe] = []
    @Published var upcomingBossCard: ComposedOverlayCard? = nil
    @Published var targetGameVersion: String = GameVersionCompatibility.currentGameVersion
    @Published var showInDock: Bool = true

    let splitTimer = SplitTimerManager()

    // Window navigation callbacks (wired by AppDelegate so OverlayView can open any window directly)
    var onOpenOnboarding: (() -> Void)?
    var onOpenImportBuild: (() -> Void)?
    var onOpenPermanentRewards: (() -> Void)?
    var onOpenAnoints: (() -> Void)?
    var onOpenSplitHistory: (() -> Void)?

    // MARK: - Private Services

    private let logWatcher = LogWatcher()
    private let itemInspector = ItemInspector()
    private let screenScanner = ScreenScanner()
    private let gearTracker = EquippedGearTracker()
    private let directoryWatcher = DirectoryWatcher(debounceInterval: 0.3)
    private let characterStore = CharacterProfileStore()
    private let onboardingKey = "ScribeHUD.HasCompletedOnboarding.v1"
    private let completedRewardsKey = "ScribeHUD.CompletedPermanentRewards.v1"
    private let showInDockKey = "ScribeHUD.ShowInDock.v1"
    private let store: GuideProgressStore
    private var bannerDismissTask: Task<Void, Never>?
    private var waystoneDismissTask: Task<Void, Never>?
    private var deathDismissTask: Task<Void, Never>?
    private var toastDismissTask: Task<Void, Never>?
    private var bossCollapseTask: Task<Void, Never>?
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
            navigation: trigger.navigation,
            bossPrep: trigger.bossPrep
        )
    }

    // MARK: - Init

    init(store: GuideProgressStore = GuideProgressStore(), loadDiskData: Bool = true) {
        self.store = store
        self.progress = store.state
        self.language = store.state.language ?? .systemDefault
        self.alwaysShowOverlay = store.state.alwaysShowOverlay ?? false
        self.tradeLeague = store.state.tradeLeague ?? TradeLinkGenerator.defaultLeague
        self.targetGameVersion = store.state.targetGameVersion ?? GameVersionCompatibility.currentGameVersion
        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: onboardingKey)
        if UserDefaults.standard.object(forKey: showInDockKey) != nil {
            self.showInDock = UserDefaults.standard.bool(forKey: showInDockKey)
        }
        self.permanentRewards = PermanentRewardsLoader.loadBundledRewards()
        self.anointRecipes = AnointCalculator.loadBundledRecipes()
        if let savedRewards = UserDefaults.standard.array(forKey: completedRewardsKey) as? [String] {
            self.completedRewardIds = Set(savedRewards)
        }
        self.screenScanner.recognitionLanguages = self.language.ocrLanguages
        self.splitTimer.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        if loadDiskData {
            self.characters = Array(characterStore.loadAll().values).sorted { $0.lastSeenAt > $1.lastSeenAt }
            if let firstChar = self.characters.first {
                self.activeCharacterName = firstChar.name
                self.splitTimer.load(from: firstChar.splitTimes)
            }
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
        itemInspector.waystoneRulesProvider = { [weak self] in
            self?.activeBuild?.waystoneRules ?? .defaultRules
        }
        itemInspector.onItemEvaluated = { [weak self] result, parsed in
            Task { @MainActor in self?.handleItemEvaluation(result, parsed: parsed) }
        }
        itemInspector.onWaystoneEvaluated = { [weak self] result in
            Task { @MainActor in self?.handleWaystoneEvaluation(result) }
        }
        screenScanner.triggersProvider = { [weak self] in
            self?.allActiveEntries.map(\.trigger).filter { $0.type == .screenOCR } ?? []
        }
        screenScanner.onTriggersMatched = { [weak self] triggers in
            Task { @MainActor in self?.handleOCRMatches(triggers) }
        }
        screenScanner.onTextRecognized = { [weak self] text in
            Task { @MainActor in self?.handleOCRText(text) }
        }
        itemInspector.onNoItemFound = { [weak self] in
            Task { @MainActor in self?.showToast("Copie um item no jogo (Cmd+C) e pressione ⌥I") }
        }
        if let url = LogWatcher.detectDefaultLogPath(customPath: progress.customLogPath) {
            logFilePath = url.path
            logWatcher.start(url: url)
        }
        directoryWatcher.onChange = { [weak self] in
            Task { @MainActor in
                self?.reloadLibrary()
                self?.showToast("Builds e Guias recarregados automaticamente")
            }
        }
        try? ScribeStorage.ensureDirectories()
        directoryWatcher.start(directories: [ScribeStorage.buildsDirectory, ScribeStorage.guidesDirectory])
        Task { await self.checkForUpdates(silent: true) }
    }

    func stopServices() {
        logWatcher.stop()
        directoryWatcher.stop()
        bannerDismissTask?.cancel(); bannerDismissTask = nil
        deathDismissTask?.cancel(); deathDismissTask = nil
        toastDismissTask?.cancel(); toastDismissTask = nil
        bossCollapseTask?.cancel(); bossCollapseTask = nil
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

    func toggleCompactMode() {
        bossCollapseTask?.cancel()
        isCompactMode.toggle()
    }

    func toggleAlwaysShowOverlay() {
        alwaysShowOverlay.toggle()
        progress.alwaysShowOverlay = alwaysShowOverlay
        store.state = progress
    }

    func applyDockPolicy() {
        NSApp.setActivationPolicy(showInDock ? .regular : .accessory)
        if showInDock {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func toggleShowInDock() {
        showInDock.toggle()
        UserDefaults.standard.set(showInDock, forKey: showInDockKey)
        applyDockPolicy()
        showToast(showInDock ? "Ícone na Dock ativado" : "Ícone oculto da Dock (apenas barra de menus)")
    }

    func showToast(_ message: String, durationSeconds: UInt64 = 3) {
        toastMessage = message
        toastDismissTask?.cancel()
        toastDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: durationSeconds * 1_000_000_000)
            guard !Task.isCancelled else { return }
            self?.toastMessage = nil
        }
    }

    func copyVendorRegex() {
        let info = activeBuild?.resolvedVendorRegexInfo(forLevel: progress.currentLevel)
        let regex = info?.regex ?? activeCard?.vendorRegex
        guard let regex, !regex.isEmpty else {
            showToast("Nenhuma vendor_regex definida na Build ativa")
            return
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(regex, forType: .string)
        if let range = info?.rangeLabel {
            showToast("Regex (\(range)) copiada! Cole na loja (Cmd + V)")
        } else {
            showToast("Regex copiada! Cole na loja (Cmd + V)")
        }
    }

    func openTradeSearch(for slot: String) {
        let weights = activeBuild?.buildWeights ?? [:]
        guard let url = TradeLinkGenerator.buildSearchURL(slot: slot, playerLevel: progress.currentLevel, buildWeights: weights, league: tradeLeague) else { return }
        NSWorkspace.shared.open(url)
    }

    func checkForUpdates(silent: Bool = false) async {
        do {
            let info = try await UpdateChecker.checkLatestRelease()
            availableUpdate = info.isUpdateAvailable ? info : nil
            if info.isUpdateAvailable {
                let alert = NSAlert()
                alert.messageText = "Nova versão do ScribeHUD disponível: v\(info.latestVersion)"
                alert.informativeText = info.releaseNotes.isEmpty ? "Baixe o novo .dmg no GitHub Releases." : String(info.releaseNotes.prefix(500))
                alert.addButton(withTitle: "Baixar .dmg")
                alert.addButton(withTitle: "Depois")
                if alert.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(info.downloadURL) }
            } else if !silent {
                showToast("ScribeHUD \(info.currentVersion) já está atualizado!")
            }
        } catch {
            if !silent { showToast("Erro ao verificar atualizações") }
        }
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
        case .levelUp(let level, let charName):
            if let charName, !charName.isEmpty, charName != activeCharacterName {
                switchCharacter(named: charName)
            }
            progress.currentLevel = level
            store.state = progress
            saveActiveCharacterProfile()
            if let matchIdx = entries.enumerated()
                .filter({ $0.element.trigger.type == .levelUp && ($0.element.trigger.level ?? Int.max) <= level })
                .max(by: { ($0.element.trigger.level ?? 0) < ($1.element.trigger.level ?? 0) })?.offset {
                activeTriggerIndex = matchIdx
            }
            lastStatusMessage = "Level Up: Nível \(level)"
        case .zoneEntered(let zone):
            progress.currentZone = zone
            isVendorOpenDetected = false
            splitTimer.recordZoneActivity(zoneName: zone)
            store.state = progress
            saveActiveCharacterProfile()
            if let matchIdx = entries.firstIndex(where: { entry in
                (entry.trigger.type == .zoneEnter || entry.trigger.type == .bossEncounter) &&
                (entry.trigger.zonePattern.map { zone.localizedCaseInsensitiveContains($0) } ?? false)
            }) {
                activeTriggerIndex = matchIdx
                let trig = entries[matchIdx].trigger
                if trig.type == .bossEncounter {
                    upcomingBossCard = nil
                } else {
                    updateUpcomingBoss(forZone: zone, entries: entries)
                }
                if trig.type == .bossEncounter || trig.contextTags.contains("single_target") {
                    bossCollapseTask?.cancel()
                    bossCollapseTask = Task { [weak self] in
                        try? await Task.sleep(nanoseconds: 4_000_000_000)
                        guard !Task.isCancelled else { return }
                        self?.isCompactMode = true
                    }
                }
            } else {
                updateUpcomingBoss(forZone: zone, entries: entries)
            }
            lastStatusMessage = "Zona: \(zone)"
        case .playerDied(let charName):
            handlePlayerDeath(characterName: charName)
        }
    }

    func handlePlayerDeath(characterName: String) {
        let weak = DeathAnalyzer.auditGear(snapshots: gearTracker.allSnapshots(), playerLevel: progress.currentLevel)
        deathReport = DeathAnalysisReport(characterName: characterName, playerLevel: progress.currentLevel, zone: progress.currentZone, weakSlots: weak, recapAdvice: nil)
        deathDismissTask?.cancel()
        deathDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 15_000_000_000)
            guard !Task.isCancelled else { return }
            self?.dismissDeathReport()
        }
    }

    func dismissDeathReport() {
        deathDismissTask?.cancel(); deathDismissTask = nil; deathReport = nil
    }

    func handleItemEvaluation(_ result: ItemEvaluationResult, parsed: ParsedItem? = nil) {
        if let parsed {
            gearTracker.record(slot: parsed.itemClass, itemName: parsed.name, itemLevel: parsed.itemLevel, rawLines: parsed.rawLines, score: result.score)
        }
        itemBanner = result
        bannerDismissTask?.cancel()
        bannerDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            guard !Task.isCancelled else { return }
            self?.dismissItemBanner()
        }
    }

    func handleOCRText(_ text: String) {
        let lower = text.lowercased()
        if let advice = DeathAnalyzer.analyzeDeathRecapOCR(text) {
            if var report = deathReport {
                report.recapAdvice = advice
                deathReport = report
            } else if lower.contains("death recap") || lower.contains("slain") {
                let weak = DeathAnalyzer.auditGear(snapshots: gearTracker.allSnapshots(), playerLevel: progress.currentLevel)
                deathReport = DeathAnalysisReport(characterName: "Personagem", playerLevel: progress.currentLevel, zone: progress.currentZone, weakSlots: weak, recapAdvice: advice)
            }
        }
        let vendorTokens = ["purchase items", "sell items", "comprar", "vender", "buy items", "finn", "renly", "una", "zarka", "shambrin", "oswald", "servi"]
        if vendorTokens.contains(where: { lower.contains($0) }) {
            isVendorOpenDetected = true
            showToast("Loja detectada! Pressione ⌥R para copiar o Regex")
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

    // MARK: - Phase 4: Characters, Onboarding & Export

    func currentCharacterSnapshot() -> CharacterProfile {
        CharacterProfile(
            name: activeCharacterName, currentLevel: progress.currentLevel, currentZone: progress.currentZone,
            linkedBuildID: activeBuild?.buildId, enabledGuideIDs: enabledGuideIds,
            completedTriggerIDs: progress.completedTriggerIds, completedTipKeys: progress.completedTipKeys,
            equippedGear: gearTracker.allSnapshots(), splitTimes: splitTimer.exportSnapshot(), lastSeenAt: Date()
        )
    }

    func saveActiveCharacterProfile() {
        var all = characterStore.loadAll()
        let snap = currentCharacterSnapshot()
        all[snap.name] = snap
        characterStore.save(all)
        characters = Array(all.values).sorted { $0.lastSeenAt > $1.lastSeenAt }
    }

    func switchCharacter(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != activeCharacterName else { return }
        saveActiveCharacterProfile()
        activeCharacterName = trimmed
        let all = characterStore.loadAll()
        if let profile = all[trimmed] {
            progress.currentLevel = profile.currentLevel; progress.currentZone = profile.currentZone
            progress.completedTriggerIds = profile.completedTriggerIDs; progress.completedTipKeys = profile.completedTipKeys
            if let bId = profile.linkedBuildID, let b = availableBuilds.first(where: { $0.buildId == bId }) { activeBuild = b; progress.activeBuildId = b.buildId }
            if !profile.enabledGuideIDs.isEmpty { enabledGuideIds = profile.enabledGuideIDs; progress.enabledGuideIds = profile.enabledGuideIDs }
            splitTimer.load(from: profile.splitTimes)
        } else {
            progress.currentLevel = 1; progress.currentZone = "Desconhecida"
            progress.completedTriggerIds = []; progress.completedTipKeys = []
            splitTimer.reset()
        }
        store.state = progress; saveActiveCharacterProfile()
        showToast("Personagem ativo: \(trimmed)")
    }

    func completeOnboarding() { hasCompletedOnboarding = true; UserDefaults.standard.set(true, forKey: onboardingKey) }

    func copyProgressMarkdown() {
        let snap = currentCharacterSnapshot()
        let weak = DeathAnalyzer.auditGear(snapshots: snap.equippedGear, playerLevel: snap.currentLevel)
        let md = ProgressExporter.generateMarkdown(character: snap, build: activeBuild, weakSlots: weak)
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(md, forType: .string)
        showToast("Resumo Markdown copiado!")
    }

    func exportProgressJSON() {
        let panel = NSSavePanel(); panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "ScribeHUD_\(activeCharacterName)_Lv\(progress.currentLevel).json"
        guard panel.runModal() == .OK, let url = panel.url,
              let data = try? ProgressExporter.encodeJSONBundle(character: currentCharacterSnapshot(), build: activeBuild) else { return }
        try? data.write(to: url, options: .atomic); showToast("Pacote JSON exportado!")
    }

    // MARK: - Phase 5: Area Layout, Waystones, Permanent Rewards & Anoints

    var estimatedCurrentAct: Int {
        switch progress.currentLevel {
        case ..<17: return 1; case 17..<33: return 2; case 33..<46: return 3
        case 46..<53: return 4; case 53..<60: return 5; default: return 6
        }
    }

    var activeBuildKeywords: [String] {
        guard let build = activeBuild else { return [] }
        var keys = [build.characterClass.lowercased()]
        if let asc = build.ascendancy?.lowercased() { keys.append(asc) }
        if build.buildWeights.values.flatMap(\.keys).contains(where: { $0.lowercased().contains("minion") }) { keys.append("minion") }
        if build.buildWeights.values.flatMap(\.keys).contains(where: { $0.lowercased().contains("spirit") }) { keys.append("spirit") }
        return Array(Set(keys))
    }

    func toggleAreaLayout() {
        showAreaLayout.toggle()
        showToast(showAreaLayout ? "Croqui da área exibido (⌥L)" : "Croqui da área oculto")
    }

    func handleWaystoneEvaluation(_ result: WaystoneEvaluationResult) {
        itemBanner = nil; waystoneBanner = result
        waystoneDismissTask?.cancel()
        waystoneDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 14 * 1_000_000_000)
            guard !Task.isCancelled else { return }
            self?.waystoneBanner = nil
        }
    }

    func dismissWaystoneBanner() { waystoneDismissTask?.cancel(); waystoneBanner = nil }

    func togglePermanentReward(id: String) {
        if completedRewardIds.contains(id) { completedRewardIds.remove(id) } else { completedRewardIds.insert(id) }
        UserDefaults.standard.set(Array(completedRewardIds), forKey: completedRewardsKey)
    }

    func pinTrigger(id: String) {
        if let idx = allActiveEntries.firstIndex(where: { $0.trigger.id == id }) {
            activeTriggerIndex = idx; isOverlayVisible = true; isCompactMode = false
            showToast("Card fixado no Overlay!")
        } else { showToast("Ative o guia de campanha para fixar este passo") }
    }

    func updateUpcomingBoss(forZone zone: String, entries: [(guide: GuideModule, trigger: GuideTrigger)]) {
        if let bossEntry = entries.first(where: { entry in
            entry.trigger.preBossZones?.contains(where: { zone.localizedCaseInsensitiveContains($0) }) == true
        }) {
            upcomingBossCard = Self.composeCard(
                trigger: bossEntry.trigger,
                sourceGuide: bossEntry.guide,
                activeBuild: activeBuild,
                currentLevel: progress.currentLevel
            )
            showToast("⚔️ Próximo Chefe: \(bossEntry.trigger.title)", durationSeconds: 4)
        } else {
            upcomingBossCard = nil
        }
    }

    func openUpcomingBossGuide() {
        guard let boss = upcomingBossCard else { return }
        pinTrigger(id: boss.triggerId)
        upcomingBossCard = nil
    }

    func dismissUpcomingBossCard() {
        upcomingBossCard = nil
    }

    var isActiveBuildIncompatible: Bool {
        guard let build = activeBuild else { return false }
        return !build.isCompatible(with: targetGameVersion)
    }

    var incompatibleActiveGuides: [GuideModule] {
        enabledGuides.filter { !$0.isCompatible(with: targetGameVersion) }
    }

    func setTargetGameVersion(_ version: String) {
        targetGameVersion = version
        progress.targetGameVersion = version
        store.state = progress
        showToast("Versão do PoE 2 definida para v\(version)")
    }

    // MARK: - Reset

    func resetProgress() {
        progress = ProgressState()
        activeTriggerIndex = 0
        store.state = progress
        lastStatusMessage = "Progresso resetado"
    }
}
