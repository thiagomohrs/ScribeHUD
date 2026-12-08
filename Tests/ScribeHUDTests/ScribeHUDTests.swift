import XCTest
import AppKit
import SwiftUI
import Compression
@testable import ScribeHUD

final class ScribeHUDTests: XCTestCase {

    // MARK: - 1. Bundled Builds and Guides Load

    func testBundledBuildsAndGuidesLoad() throws {
        try ScribeStorage.ensureDirectories()
        let builds = ScribeStorage.loadAllBuilds()
        let guides = ScribeStorage.loadAllGuides()

        XCTAssertTrue(builds.contains { $0.buildId == "infernalist_army_1_0" })
        XCTAssertTrue(guides.contains { $0.guideId == "campaign_acts_1_6" && $0.category == .campaign })
        XCTAssertTrue(guides.contains { $0.guideId == "forgemaster_craft_1_0" && $0.category == .craft })
    }

    // MARK: - 2. Context Tag Composition

    @MainActor
    func testContextTagComposition() throws {
        try ScribeStorage.ensureDirectories()
        let build = try XCTUnwrap(ScribeStorage.loadAllBuilds().first { $0.buildId == "infernalist_army_1_0" })
        let campaign = try XCTUnwrap(ScribeStorage.loadAllGuides().first { $0.guideId == "campaign_acts_1_6" })
        let bossTrigger = try XCTUnwrap(campaign.triggers.first { $0.id == "camp_boss_geonor" })

        let card = GuideEngine.composeCard(trigger: bossTrigger, sourceGuide: campaign, activeBuild: build, currentLevel: 15)
        XCTAssertFalse(card.buildOverrideTips.isEmpty)
        let joined = card.buildOverrideTips.joined(separator: " ")
        XCTAssertTrue(joined.contains("Flammability") || joined.contains("Pain Offering"))

        let asc2Trigger = try XCTUnwrap(campaign.triggers.first { $0.id == "camp_ascendancy_2" })
        let lvl36Card = GuideEngine.composeCard(trigger: asc2Trigger, sourceGuide: campaign, activeBuild: build, currentLevel: 36)
        XCTAssertTrue(lvl36Card.gemMilestone?.gems.contains("Muster") == true)

        let freythorn = try XCTUnwrap(campaign.triggers.first { $0.id == "camp_freythorn" })
        let navCard = GuideEngine.composeCard(trigger: freythorn, sourceGuide: campaign, activeBuild: build, currentLevel: 12)
        XCTAssertEqual(navCard.navigation?.priority, "optional_spirit")
        XCTAssertFalse(navCard.navigation?.landmarkTell.isEmpty ?? true)
        XCTAssertNotNil(navCard.coopTip)
    }

    // MARK: - 3. PoB2 Import Roundtrip

    func testPoB2ImportRoundtrip() throws {
        let xml = """
        <PathOfBuilding><Build className="Witch" ascendClassName="Infernalist" level="60"/><Skills><Skill><Gem nameSpec="Skeletal Arsonists" level="14"/></Skill></Skills><Items><Item>+2 to Level of all Minion Skills\n+40 to Spirit</Item></Items></PathOfBuilding>
        """
        let compressed = zlibCompress(xml)
        let pobCode = compressed.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")

        let result = try BuildImporter.importFromPoBCode(pobCode)
        XCTAssertEqual(result.characterClass, "Witch")
        XCTAssertEqual(result.ascendancy, "Infernalist")
        XCTAssertTrue(result.gemProgression.flatMap(\.gems).contains("Skeletal Arsonists"))
    }

    // MARK: - 4. Web URL HTML Parsing

    func testWebURLHTMLParsing() throws {
        let html = """
        <html><head><title>Witch Infernalist Minions PoE 2</title></head>
        <body><h1>Witch Infernalist Minions</h1>
        <div class="skills">Skeletal Arsonists, Flame Wall</div>
        </body></html>
        """
        let url = try XCTUnwrap(URL(string: "https://maxroll.gg/poe2/builds/witch-infernalist"))
        let result = BuildImporter.parseWebHTML(html, url: url)
        XCTAssertEqual(result.source?.platform, "maxroll")
        XCTAssertEqual(result.characterClass, "Witch")
        XCTAssertEqual(result.ascendancy, "Infernalist")
        let allGems = result.gemProgression.flatMap(\.gems)
        XCTAssertTrue(allGems.contains("Skeletal Arsonists"))
        XCTAssertTrue(allGems.contains("Flame Wall"))
    }

    // MARK: - 5. LogWatcher, ItemInspector, and OCR

    func testLogWatcherAndItemInspectorAndOCR() throws {
        XCTAssertEqual(
            LogWatcher.parseLine("2026/12/07 10:00:00 123 [INFO Client 1] : MyWitch (Infernalist) is now level 36"),
            .levelUp(level: 36, characterName: "MyWitch")
        )
        XCTAssertEqual(
            LogWatcher.parseLine("2026/12/07 10:01:00 123 [INFO Client 1] : You have entered Clearfell Encampment."),
            .zoneEntered(zoneName: "Clearfell Encampment")
        )

        try ScribeStorage.ensureDirectories()
        let build = try XCTUnwrap(ScribeStorage.loadAllBuilds().first { $0.buildId == "infernalist_army_1_0" })
        let sampleItem = try XCTUnwrap(ItemInspector.parseClipboardText("""
        Item Class: Sceptres
        Rarity: Rare
        Rapture Call
        --------
        +2 to Level of all Minion Skills
        +45 to Spirit
        +38% increased Minion Damage
        """))
        let eval = ItemInspector.evaluate(item: sampleItem, weights: build.buildWeights)
        XCTAssertTrue(eval.isUpgrade)
        XCTAssertGreaterThanOrEqual(eval.score, 14.0)

        let craft = try XCTUnwrap(ScribeStorage.loadAllGuides().first { $0.guideId == "forgemaster_craft_1_0" })
        let bench = try XCTUnwrap(craft.triggers.first { $0.id == "ocr_forgemaster_bench" })
        let t0 = Date()
        let m1 = ScreenScanner.matchTriggers(recognizedText: "Forgemaster's Bench", triggers: [bench], lastTriggeredAt: [:], now: t0, cooldown: 30)
        XCTAssertEqual(m1.count, 1)
        let m2 = ScreenScanner.matchTriggers(recognizedText: "Forgemaster's Bench", triggers: [bench], lastTriggeredAt: [bench.id: t0], now: t0.addingTimeInterval(15), cooldown: 30)
        XCTAssertEqual(m2.count, 0)
    }

    func testLocalizationAndMultiLanguageParsing() {
        XCTAssertEqual(AppLanguage.allCases.count, 10)
        for lang in AppLanguage.allCases {
            for key in L10nKey.allCases {
                XCTAssertFalse(L10n.t(key, lang).isEmpty, "Missing translation for \(key) in \(lang)")
            }
        }

        XCTAssertEqual(LogWatcher.parseLine("2026/12/07 10:00:00 [INFO] : MinhaBruxa (Infernalist) agora é nível 22"), .levelUp(level: 22, characterName: "MinhaBruxa"))
        XCTAssertEqual(LogWatcher.parseLine("2026/12/07 10:01:00 [INFO] : Você entrou em Freythorn."), .zoneEntered(zoneName: "Freythorn"))
        XCTAssertEqual(LogWatcher.parseLine("2026/12/07 10:02:00 [INFO] : Vous avez pénétré dans Clearfell."), .zoneEntered(zoneName: "Clearfell"))
        XCTAssertEqual(LogWatcher.parseLine("2026/12/07 10:03:00 [INFO] : Ihr habt Ogham Manor betreten."), .zoneEntered(zoneName: "Ogham Manor"))

        let ptItem = ItemInspector.parseClipboardText("Classe do Item: Cetros\nRaridade: Raro\nCetro Infernal\n+2 to Level of all Minion Skills")
        XCTAssertEqual(ptItem?.itemClass, "Sceptre")
    }

    func testPhase3DeathPobbInTradeAndUpdates() throws {
        // 1. Death regex
        XCTAssertEqual(
            LogWatcher.parseLine("2026/12/07 14:00:00 123 [INFO Client 1] : InfernalWitch has been slain."),
            .playerDied(characterName: "InfernalWitch")
        )

        // 2. Weak gear audit + Death Recap OCR
        let snap = EquippedItemSnapshot(slot: "Helmet", itemName: "Old Hood", itemLevel: 18, hasLife: false, hasEnergyShield: false, hasResistance: false, score: 2.0, inspectedAt: Date())
        let weak = DeathAnalyzer.auditGear(snapshots: ["Helmet": snap], playerLevel: 42)
        XCTAssertEqual(weak.count, 1)
        XCTAssertEqual(weak.first?.slot, "Helmet")
        let fireAdvice = DeathAnalyzer.analyzeDeathRecapOCR("Death Recap: Killed by Fire Damage Ignited")
        XCTAssertNotNil(fireAdvice)

        // 3. pobb.in normalization
        XCTAssertEqual(BuildImporter.normalizePobbInURL("https://pobb.in/AbCd1234")?.absoluteString, "https://pobb.in/AbCd1234/raw")
        XCTAssertEqual(BuildImporter.normalizePobbInURL("pobb.in/XyZ987/raw")?.absoluteString, "https://pobb.in/XyZ987/raw")
        XCTAssertNil(BuildImporter.normalizePobbInURL("eJx12345Base64Code"))

        // 4. Trade 2 link generator
        let tradeURL = try XCTUnwrap(TradeLinkGenerator.buildSearchURL(slot: "Sceptre", playerLevel: 42, buildWeights: ["Sceptre": ["+Level of all Minion Skills": 10.0, "Spirit": 7.5]]))
        XCTAssertTrue(tradeURL.absoluteString.contains("pathofexile.com/trade2/search/poe2/"))
        XCTAssertTrue(tradeURL.absoluteString.contains("Conquerors%20of%20Wraeclast"))

        // 5. Semver update checker
        XCTAssertTrue(UpdateChecker.isNewerVersion("v1.2.0", than: "1.0.0"))
        XCTAssertFalse(UpdateChecker.isNewerVersion("v1.0.0", than: "1.0.0"))
    }

    @MainActor
    func testPhase4DynamicRegexCharactersSplitsAndExport() throws {
        // 1. Dynamic vendor regex by level
        let build = try XCTUnwrap(ScribeStorage.loadAllBuilds().first { $0.buildId == "infernalist_army_1_0" })
        XCTAssertEqual(build.resolvedVendorRegex(forLevel: 10), "movement|minion|spirit|sceptre")
        XCTAssertEqual(build.resolvedVendorRegex(forLevel: 24), "movement|\\+1.*minion|spirit|life")
        XCTAssertEqual(build.resolvedVendorRegex(forLevel: 44), "movement|\\+2.*minion|spirit|resistance")
        XCTAssertEqual(build.resolvedVendorRegex(forLevel: 70), "movement|\\+[34].*minion|spirit|energy shield")

        // 2. Split timer Act transition
        let timer = SplitTimerManager()
        timer.recordZoneActivity(zoneName: "Clearfell")
        XCTAssertEqual(timer.currentAct, 1)
        timer.currentActElapsed = 1200
        timer.recordZoneActivity(zoneName: "Ardura Caravan")
        XCTAssertEqual(timer.currentAct, 2)
        XCTAssertEqual(timer.actDurations[1], 1200)

        // 3. Multi-character automatic switching
        let engine = GuideEngine(loadDiskData: false)
        engine.handleLogEvent(.levelUp(level: 18, characterName: "WitchAlpha"))
        XCTAssertEqual(engine.activeCharacterName, "WitchAlpha")
        XCTAssertEqual(engine.progress.currentLevel, 18)
        engine.handleLogEvent(.levelUp(level: 5, characterName: "RangerBeta"))
        XCTAssertEqual(engine.activeCharacterName, "RangerBeta")
        XCTAssertEqual(engine.progress.currentLevel, 5)
        engine.switchCharacter(named: "WitchAlpha")
        XCTAssertEqual(engine.progress.currentLevel, 18)

        // 4. Markdown & JSON export
        let snap = engine.currentCharacterSnapshot()
        let md = ProgressExporter.generateMarkdown(character: snap, build: build, weakSlots: [])
        XCTAssertTrue(md.contains("WitchAlpha"))
        XCTAssertTrue(md.contains(build.title))
        let jsonData = try ProgressExporter.encodeJSONBundle(character: snap, build: build)
        XCTAssertFalse(jsonData.isEmpty)
    }

    // MARK: - Helpers

    private func zlibCompress(_ string: String) -> Data {
        let src = [UInt8](string.utf8)
        var dst = [UInt8](repeating: 0, count: max(src.count * 2, 256))
        let count = compression_encode_buffer(&dst, dst.count, src, src.count, nil, COMPRESSION_ZLIB)
        XCTAssertGreaterThan(count, 0)
        return Data(dst[0..<count])
    }

    @MainActor
    func testRenderDocumentationScreenshotsIfRequested() throws {
        guard ProcessInfo.processInfo.environment["SCRIBEHUD_RENDER_SCREENSHOTS"] == "1" else { return }
        _ = NSApplication.shared
        let outDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("docs/screenshots", isDirectory: true)
        try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        try ScribeStorage.ensureDirectories()

        let bg = LinearGradient(colors: [Color(red: 0.09, green: 0.08, blue: 0.12), Color(red: 0.03, green: 0.03, blue: 0.05)], startPoint: .topLeading, endPoint: .bottomTrailing)
        let darkWinBg = Color(red: 0.11, green: 0.11, blue: 0.13)
        let engine = GuideEngine(loadDiskData: true)

        // 1. Overlay Navegação + Croqui da Área (⌥L)
        engine.progress.currentLevel = 12; engine.progress.currentZone = "Freythorn"; engine.isInteractive = true; engine.showAreaLayout = true
        if let idx = engine.allActiveEntries.firstIndex(where: { $0.trigger.id == "camp_freythorn" }) { engine.activeTriggerIndex = idx }
        try renderSnapshot(OverlayView(engine: engine).padding(24).background(bg), size: CGSize(width: 440, height: 700), to: outDir.appendingPathComponent("overlay-navigation.png"))

        // 2. Overlay Avaliação de Item (⌥I) + Ascendência
        engine.showAreaLayout = false; engine.progress.currentLevel = 36; engine.progress.currentZone = "Ziggurat Encampment"
        if let idx = engine.allActiveEntries.firstIndex(where: { $0.trigger.id == "camp_ascendancy_2" }) { engine.activeTriggerIndex = idx }
        if let build = engine.activeBuild, let parsed = ItemInspector.parseClipboardText("Item Class: Sceptres\nRarity: Rare\nRapture Call\n--------\n+2 to Level of all Minion Skills\n+45 to Spirit\n+38% increased Minion Damage") {
            engine.itemBanner = ItemInspector.evaluate(item: parsed, weights: build.buildWeights)
        }
        try renderSnapshot(OverlayView(engine: engine).padding(24).background(bg), size: CGSize(width: 440, height: 600), to: outDir.appendingPathComponent("overlay-item-eval.png"))

        // 3. Overlay Waystone Risk Card (⌥I)
        engine.itemBanner = nil; engine.progress.currentLevel = 78; engine.progress.currentZone = "Atlas Hideout"
        let wsSample = "Item Class: Waystones\nRarity: Rare\nBlighted Reach\nWaystone (Tier 15)\n--------\nWaystone Tier: 15\nItem Rarity: +85%\nMonster Pack Size: +28%\nWaystone Drop Chance: +140%\n--------\nMonsters Reflect 18% of Elemental Damage\nPlayers have 60% less Recovery Rate of Life\n42% increased Item Rarity\n20% increased Monster Pack Size\n--------\nCorrupted"
        engine.waystoneBanner = WaystoneInspector.evaluateWaystone(text: wsSample, rules: engine.activeBuild?.waystoneRules ?? .defaultRules)
        try renderSnapshot(OverlayView(engine: engine).padding(24).background(bg), size: CGSize(width: 440, height: 640), to: outDir.appendingPathComponent("overlay-waystone.png"))

        // 4. Janelas Auxiliares (Importar Build, Recompensas Permanentes, Calculadora de Unções)
        try renderSnapshot(ImportBuildView(engine: engine).background(darkWinBg).preferredColorScheme(.dark).frame(width: 620, height: 540), size: CGSize(width: 620, height: 540), to: outDir.appendingPathComponent("import-build-hub.png"))
        engine.progress.currentLevel = 28; engine.completedRewardIds = ["rew_act1_beira_cold", "rew_act1_crowbell_passives"]
        try renderSnapshot(PermanentRewardsView(engine: engine).padding(8).background(darkWinBg).preferredColorScheme(.dark).frame(width: 600, height: 520), size: CGSize(width: 600, height: 520), to: outDir.appendingPathComponent("permanent-rewards.png"))
        try renderSnapshot(AnointView(engine: engine).padding(8).background(darkWinBg).preferredColorScheme(.dark).frame(width: 580, height: 500), size: CGSize(width: 580, height: 500), to: outDir.appendingPathComponent("anoint-calculator.png"))
    }

    @MainActor
    private func renderSnapshot<V: View>(_ view: V, size: CGSize, to url: URL) throws {
        let hosting = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
        hosting.frame = NSRect(origin: .zero, size: size)
        hosting.appearance = NSAppearance(named: .darkAqua)
        hosting.layoutSubtreeIfNeeded()
        let rep = try XCTUnwrap(hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds))
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        let png = try XCTUnwrap(rep.representation(using: .png, properties: [:]))
        try png.write(to: url)
    }

    func testPhase5WaystoneRewardsAndAnoints() throws {
        // 1. Waystone Risk Classification
        let dangerousMap = "Item Class: Waystones\nRarity: Rare\nBlighted Reach\nWaystone (Tier 15)\n--------\nWaystone Tier: 15\nItem Rarity: +85%\nMonster Pack Size: +28%\nWaystone Drop Chance: +140%\n--------\nMonsters Reflect 18% of Elemental Damage\nPlayers have 60% less Recovery Rate of Life and Energy Shield\n42% increased Item Rarity\n20% increased Monster Pack Size\n--------\nCorrupted"
        let wsResult = try XCTUnwrap(WaystoneInspector.evaluateWaystone(text: dangerousMap))
        XCTAssertEqual(wsResult.tier, 15)
        XCTAssertTrue(wsResult.isCorrupted)
        XCTAssertEqual(wsResult.riskLevel, .dangerous)
        XCTAssertGreaterThanOrEqual(wsResult.avoidMatches.count, 2)
        XCTAssertGreaterThanOrEqual(wsResult.seekMatches.count, 2)

        let safeMap = "Item Class: Waystones\nRarity: Magic\nWaystone (Tier 4)\n--------\nWaystone Tier: 4\n30% increased Item Rarity\n15% increased Monster Pack Size"
        let safeResult = try XCTUnwrap(WaystoneInspector.evaluateWaystone(text: safeMap))
        XCTAssertEqual(safeResult.riskLevel, .safe)
        XCTAssertTrue(safeResult.avoidMatches.isEmpty)

        // 2. Permanent Rewards "Deveria ter pego" filter
        let rewards = PermanentRewardsLoader.loadBundledRewards()
        XCTAssertGreaterThanOrEqual(rewards.count, 10)
        let shouldHave = PermanentRewardsLoader.filter(rewards, completedIds: ["rew_act1_beira_cold"], currentAct: 2, filter: .shouldHave, search: "")
        XCTAssertFalse(shouldHave.contains { $0.id == "rew_act1_beira_cold" })
        XCTAssertTrue(shouldHave.allSatisfy { $0.act <= 2 })
        XCTAssertTrue(shouldHave.contains { $0.id == "rew_act1_king_mists_spirit" })

        // 3. Anoint Calculator from Distilled Emotions inventory (multiplicity check)
        let recipes = AnointCalculator.loadBundledRecipes()
        XCTAssertGreaterThanOrEqual(recipes.count, 10)
        let craftable1 = AnointCalculator.craftableRecipes(from: recipes, inventory: ["Ire": 1, "Guilt": 1, "Greed": 1])
        XCTAssertTrue(craftable1.contains { $0.notable == "Restless Dead" })
        XCTAssertFalse(craftable1.contains { $0.notable == "Essence of the Mountain" })

        let craftable2 = AnointCalculator.craftableRecipes(from: recipes, inventory: ["Ire": 2, "Guilt": 1])
        XCTAssertTrue(craftable2.contains { $0.notable == "Essence of the Mountain" })
    }

    @MainActor
    func testPreBossBriefingTriggersBeforeArena() throws {
        let engine = GuideEngine(loadDiskData: true)
        // Enter zone preceding Count Geonor (Ogham Manor)
        engine.handleLogEvent(.zoneEntered(zoneName: "Ogham Village"))
        XCTAssertNotNil(engine.upcomingBossCard)
        XCTAssertEqual(engine.upcomingBossCard?.triggerId, "camp_boss_geonor")
        let prep = try XCTUnwrap(engine.upcomingBossCard?.bossPrep)
        XCTAssertTrue(prep.resistantTo.contains("Cold"))
        XCTAssertTrue(prep.weakTo.contains("Fire"))
        XCTAssertFalse(prep.recommendedSwaps.isEmpty)

        // Entering the actual boss arena clears the pre-boss banner and activates the boss card
        engine.handleLogEvent(.zoneEntered(zoneName: "Ogham Manor"))
        XCTAssertNil(engine.upcomingBossCard)
        XCTAssertEqual(engine.activeCard?.triggerId, "camp_boss_geonor")
    }

    @MainActor
    func testGameVersionCompatibility() {
        let guideV04 = GuideModule(guideId: "g_04", title: "Old Campaign", supportedGameVersions: ["0.4"])
        XCTAssertTrue(guideV04.isCompatible(with: "0.4"))
        XCTAssertTrue(guideV04.isCompatible(with: "0.4.2"))
        XCTAssertFalse(guideV04.isCompatible(with: "0.5"))
        XCTAssertFalse(guideV04.isCompatible(with: "1.0"))
        XCTAssertEqual(guideV04.versionBadge, "v0.4")

        let guideMulti = GuideModule(guideId: "g_multi", title: "Multi Patch", supportedGameVersions: ["0.4", "0.5"])
        XCTAssertTrue(guideMulti.isCompatible(with: "0.4"))
        XCTAssertTrue(guideMulti.isCompatible(with: "0.5"))
        XCTAssertFalse(guideMulti.isCompatible(with: "1.0"))

        let legacyGuide = GuideModule(guideId: "g_legacy", title: "Legacy 1.0", gameVersion: "1.0.0")
        XCTAssertTrue(legacyGuide.isCompatible(with: "1.0"))
        XCTAssertFalse(legacyGuide.isCompatible(with: "0.5"))

        let engine = GuideEngine(loadDiskData: true)
        engine.setTargetGameVersion("1.0")
        XCTAssertFalse(engine.isActiveBuildIncompatible)
        XCTAssertTrue(engine.incompatibleActiveGuides.isEmpty)

        engine.setTargetGameVersion("0.5")
        XCTAssertTrue(engine.isActiveBuildIncompatible)
        XCTAssertFalse(engine.incompatibleActiveGuides.isEmpty)
    }
}
