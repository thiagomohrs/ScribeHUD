import Foundation
import Combine

@MainActor
final class SplitTimerManager: ObservableObject {
    @Published var currentAct: Int = 1
    @Published var actDurations: [Int: TimeInterval] = [:]
    @Published var currentActElapsed: TimeInterval = 0
    @Published var totalCampaignElapsed: TimeInterval = 0
    @Published var isRunning: Bool = false

    private var timer: Timer?

    func start() {
        guard !isRunning else { return }
        isRunning = true
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
    }

    func pause() {
        isRunning = false
        timer?.invalidate()
        timer = nil
    }

    func toggle() {
        isRunning ? pause() : start()
    }

    func reset() {
        pause()
        currentAct = 1
        actDurations = [:]
        currentActElapsed = 0
        totalCampaignElapsed = 0
    }

    func load(from snapshot: SplitSnapshot) {
        pause()
        currentAct = snapshot.currentAct
        actDurations = snapshot.actDurations
        currentActElapsed = snapshot.currentActElapsed
        totalCampaignElapsed = snapshot.totalCampaignElapsed
        if snapshot.isRunning { start() }
    }

    func exportSnapshot() -> SplitSnapshot {
        SplitSnapshot(
            currentAct: currentAct,
            actDurations: actDurations,
            currentActElapsed: currentActElapsed,
            totalCampaignElapsed: totalCampaignElapsed,
            isRunning: isRunning
        )
    }

    func recordZoneActivity(zoneName: String) {
        if !isRunning { start() }
        let detectedAct = Self.detectAct(forZone: zoneName, currentAct: currentAct)
        guard detectedAct > currentAct else { return }
        actDurations[currentAct] = currentActElapsed
        currentAct = detectedAct
        currentActElapsed = 0
    }

    static func detectAct(forZone zone: String, currentAct: Int) -> Int {
        let lower = zone.lowercased()
        let act1 = ["clearfell", "grelwood", "freythorn", "ogham"]
        let act2 = ["ardura", "vastiri", "keth", "deshar", "dreadnought"]
        let act3 = ["ziggurat", "azak", "jiquani", "aggorat", "black chambers"]
        let act4to6 = ["cruel"]
        let act7 = ["refuge", "atlas", "waystone", "ziggurat refuge"]

        if act1.contains(where: { lower.contains($0) }) { return 1 }
        if act2.contains(where: { lower.contains($0) }) { return 2 }
        if act3.contains(where: { lower.contains($0) }) { return 3 }
        if act4to6.contains(where: { lower.contains($0) }) { return max(4, currentAct) }
        if act7.contains(where: { lower.contains($0) }) { return 7 }
        return currentAct
    }

    nonisolated static func formatDuration(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return String(format: "%02d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    var compactSummary: String {
        let actLabel = currentAct == 7 ? "Endgame" : "Act \(currentAct)"
        let current = Self.formatDuration(currentActElapsed)
        let total = Self.formatDuration(totalCampaignElapsed)
        return "\(actLabel) • \(current) | Total \(total)"
    }

    private func tick() {
        guard isRunning else { return }
        currentActElapsed += 1
        totalCampaignElapsed += 1
    }
}
