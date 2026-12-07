import Foundation
import AppKit
import ScreenCaptureKit
import Vision

final class ScreenScanner {
    var scanOnlyWhenGameFocused: Bool = false
    var recognitionLanguages: [String] = ["en-US"]
    var triggersProvider: (() -> [GuideTrigger])?
    var onTriggersMatched: (([GuideTrigger]) -> Void)?
    var onTextRecognized: ((String) -> Void)?
    var onError: ((String) -> Void)?

    private var lastTriggeredAt: [String: Date] = [:]
    private var isScanning = false

    /// Single-shot manual screen capture + Vision OCR (GGG ToS compliant: 1 capture per manual key press).
    func scanNow(ignoreFocus: Bool = true) {
        guard !isScanning else { return }
        isScanning = true

        Task.detached(priority: .utility) { [weak self] in
            guard let self else { return }
            defer { self.isScanning = false }

            if !ignoreFocus && self.scanOnlyWhenGameFocused && !Self.isGameFocused() {
                return
            }

            guard let triggers = self.triggersProvider?(), !triggers.isEmpty else { return }

            do {
                let text = try await self.captureAndRecognize()
                self.onTextRecognized?(text)
                let matched = Self.matchTriggers(
                    recognizedText: text,
                    triggers: triggers,
                    lastTriggeredAt: self.lastTriggeredAt,
                    now: Date()
                )
                if !matched.isEmpty {
                    let now = Date()
                    for trigger in matched {
                        self.lastTriggeredAt[trigger.id] = now
                    }
                    self.onTriggersMatched?(matched)
                }
            } catch {
                self.onError?(error.localizedDescription)
            }
        }
    }

    // MARK: - Private

    private func captureAndRecognize() async throws -> String {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        guard let display = content.displays.first else { return "" }

        let filter = SCContentFilter(display: display, excludingWindows: [])
        let config = SCStreamConfiguration()
        config.width = Int(display.frame.width)
        config.height = Int(display.frame.height)
        config.showsCursor = false
        config.minimumFrameInterval = CMTime(value: 1, timescale: 30)

        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        return try Self.recognizeText(in: image, languages: recognitionLanguages)
    }

    private static func recognizeText(in image: CGImage, languages: [String] = ["en-US", "pt-BR"]) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .fast
        request.usesLanguageCorrection = false
        request.recognitionLanguages = languages

        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        try handler.perform([request])

        guard let observations = request.results else { return "" }
        return observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }

    private static func isGameFocused() -> Bool {
        guard let app = NSWorkspace.shared.frontmostApplication else { return false }
        let name = app.localizedName ?? ""
        let bundleId = app.bundleIdentifier ?? ""
        let haystack = name.lowercased() + bundleId.lowercased()
        return haystack.contains("path of exile") || haystack.contains("pathofexile")
    }

    // MARK: - Pure Matching

    static func matchTriggers(
        recognizedText: String,
        triggers: [GuideTrigger],
        lastTriggeredAt: [String: Date],
        now: Date = Date(),
        cooldown: TimeInterval = 30.0
    ) -> [GuideTrigger] {
        let lowered = recognizedText.lowercased()

        return triggers.filter { trigger in
            if let last = lastTriggeredAt[trigger.id], now.timeIntervalSince(last) < cooldown {
                return false
            }

            switch trigger.type {
            case .screenOCR:
                guard let keywords = trigger.ocrKeywords, !keywords.isEmpty else { return false }
                return keywords.contains { lowered.contains($0.lowercased()) }
            case .bossEncounter:
                guard let boss = trigger.bossName else { return false }
                return lowered.contains(boss.lowercased())
            case .zoneEnter:
                guard let pattern = trigger.zonePattern else { return false }
                return lowered.contains(pattern.lowercased())
            default:
                return false
            }
        }
    }
}
