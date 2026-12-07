import Foundation

// MARK: - LogEvent

enum LogEvent: Equatable, Sendable {
    case levelUp(level: Int, characterName: String?)
    case zoneEntered(zoneName: String)
    case playerDied(characterName: String)
}

// MARK: - LogWatcher

final class LogWatcher {
    var onEvent: ((LogEvent) -> Void)?
    var onStatusChange: ((String, Bool) -> Void)?

    private var fileHandle: FileHandle?
    private var dispatchSource: DispatchSourceFileSystemObject?
    private var buffer: String = ""
    private let queue = DispatchQueue(label: "scribehud.logwatcher")
    private let levelUpRegex: NSRegularExpression
    private let zoneRegex: NSRegularExpression

    init() {
        levelUpRegex = try! NSRegularExpression(
            pattern: "(?:([A-Za-z0-9_]+)\\s+)?is now level (\\d+)",
            options: []
        )
        zoneRegex = try! NSRegularExpression(
            pattern: "You have entered (.+?)\\.",
            options: []
        )
    }

    deinit {
        stop()
    }

    // MARK: - Path Detection

    static func detectDefaultLogPath(customPath: String? = nil) -> URL? {
        if let customPath, !customPath.isEmpty {
            let url = URL(fileURLWithPath: (customPath as NSString).expandingTildeInPath)
            return FileManager.default.fileExists(atPath: url.path) ? url : nil
        }

        let home = FileManager.default.homeDirectoryForCurrentUser
        let candidates = [
            home.appendingPathComponent("Library/Application Support/Path of Exile 2/logs/Client.txt"),
            home.appendingPathComponent("Library/Application Support/Steam/steamapps/common/Path of Exile 2/logs/Client.txt")
        ]

        for url in candidates where FileManager.default.fileExists(atPath: url.path) {
            return url
        }

        return nil
    }

    // MARK: - Start / Stop

    func start(url: URL) {
        queue.async { [weak self] in
            guard let self else { return }
            self.stopInternal()

            guard let handle = try? FileHandle(forReadingFrom: url) else {
                self.onStatusChange?("Failed to open log file", false)
                return
            }

            handle.seekToEndOfFile()
            self.fileHandle = handle
            self.buffer = ""
            self.onStatusChange?("Watching: \(url.lastPathComponent)", true)

            let fd = handle.fileDescriptor
            let source = DispatchSource.makeFileSystemObjectSource(
                fileDescriptor: fd,
                eventMask: [.write, .extend, .delete, .rename],
                queue: self.queue
            )

            source.setEventHandler { [weak self] in
                self?.handleFileEvent()
            }
            source.setCancelHandler { [weak self] in
                try? self?.fileHandle?.close()
                self?.fileHandle = nil
            }

            self.dispatchSource = source
            source.resume()
        }
    }

    func stop() {
        queue.async { [weak self] in
            self?.stopInternal()
        }
    }

    private func stopInternal() {
        dispatchSource?.cancel()
        dispatchSource = nil
        try? fileHandle?.close()
        fileHandle = nil
        buffer = ""
        onStatusChange?("Stopped", false)
    }

    // MARK: - File Event Handling

    private func handleFileEvent() {
        guard let handle = fileHandle else { return }

        let eventMask = dispatchSource?.data ?? []
        if eventMask.contains(.delete) || eventMask.contains(.rename) {
            onStatusChange?("Log file moved or deleted", false)
            stopInternal()
            return
        }

        let data = handle.readDataToEndOfFile()
        guard !data.isEmpty else { return }
        guard let newText = String(data: data, encoding: .utf8) else { return }

        buffer += newText
        let lines = buffer.components(separatedBy: "\n")
        buffer = lines.last ?? ""

        for line in lines.dropLast() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty, let event = Self.parseLine(trimmed) else { continue }
            onEvent?(event)
        }
    }

    // MARK: - Line Parsing

    static func parseLine(_ line: String) -> LogEvent? {
        let range = NSRange(line.startIndex..., in: line)
        let nsLine = line as NSString

        let levelPatterns = [
            "(?:([A-Za-z0-9_]+)\\s+(?:\\([^)]*\\)\\s+)?)?is now level (\\d+)",
            "(?:([A-Za-z0-9_]+)\\s+(?:\\([^)]*\\)\\s+)?)?agora é nível (\\d+)",
            "(?:([A-Za-z0-9_]+)\\s+(?:\\([^)]*\\)\\s+)?)?ahora es nivel (\\d+)",
            "(?:([A-Za-z0-9_]+)\\s+(?:\\([^)]*\\)\\s+)?)?ist jetzt Stufe (\\d+)",
            "(?:([A-Za-z0-9_]+)\\s+(?:\\([^)]*\\)\\s+)?)?est maintenant niveau (\\d+)",
            "(?:([A-Za-z0-9_]+)\\s+(?:\\([^)]*\\)\\s+)?)?теперь (\\d+) уровня",
            "(?:([A-Za-z0-9_]+)\\s+(?:\\([^)]*\\)\\s+)?)?레벨 (\\d+)",
            "(?:([A-Za-z0-9_]+)\\s+(?:\\([^)]*\\)\\s+)?)?レベル(\\d+)になりました",
            "(?:([A-Za-z0-9_]+)\\s+(?:\\([^)]*\\)\\s+)?)?已达到\\s*(\\d+)\\s*级",
            "(?:([A-Za-z0-9_]+)\\s+(?:\\([^)]*\\)\\s+)?)?เลเวล\\s*(\\d+)"
        ]
        for pattern in levelPatterns {
            if let match = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]).firstMatch(in: line, options: [], range: range),
               match.numberOfRanges >= 3 {
                let charNameRange = match.range(at: 1)
                let levelRange = match.range(at: 2)
                let charName = charNameRange.location != NSNotFound ? nsLine.substring(with: charNameRange) : nil
                let level = Int(nsLine.substring(with: levelRange)) ?? 0
                return .levelUp(level: level, characterName: charName)
            }
        }

        let zonePatterns = [
            "You have entered (.+?)\\.",
            "Você entrou em (.+?)\\.",
            "Has entrado (?:a|en) (.+?)\\.",
            "Ihr habt (.+?) betreten\\.",
            "Vous avez pénétré dans (.+?)\\.",
            "Вы вошли в область (.+?)\\.",
            "(.+?)에 진입했습니다\\.",
            "(.+?)に入りました。",
            "你已进入(.+?)。",
            "คุณได้เข้าสู่\\s*(.+?)(?:\\.|$)"
        ]
        for pattern in zonePatterns {
            if let match = try? NSRegularExpression(pattern: pattern, options: []).firstMatch(in: line, options: [], range: range),
               match.numberOfRanges >= 2 {
                let zoneName = nsLine.substring(with: match.range(at: 1)).trimmingCharacters(in: .whitespaces)
                return .zoneEntered(zoneName: zoneName)
            }
        }

        let deathPatterns = [
            ":\\s*([^:]+?)\\s+has been slain\\.",
            ":\\s*([^:]+?)\\s+foi derrotado\\.",
            ":\\s*([^:]+?)\\s+ha sido asesinado\\.",
            ":\\s*([^:]+?)\\s+wurde getötet\\.",
            ":\\s*([^:]+?)\\s+a été tué\\."
        ]
        for pattern in deathPatterns {
            if let match = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]).firstMatch(in: line, options: [], range: range),
               match.numberOfRanges >= 2 {
                let charName = nsLine.substring(with: match.range(at: 1)).trimmingCharacters(in: .whitespaces)
                if !charName.isEmpty {
                    return .playerDied(characterName: charName)
                }
            }
        }

        return nil
    }
}
