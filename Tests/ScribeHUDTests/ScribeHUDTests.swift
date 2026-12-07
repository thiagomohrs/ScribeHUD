import XCTest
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

    // MARK: - Helpers

    private func zlibCompress(_ string: String) -> Data {
        let src = [UInt8](string.utf8)
        var dst = [UInt8](repeating: 0, count: max(src.count * 2, 256))
        let count = compression_encode_buffer(&dst, dst.count, src, src.count, nil, COMPRESSION_ZLIB)
        XCTAssertGreaterThan(count, 0)
        return Data(dst[0..<count])
    }
}
