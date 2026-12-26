import Foundation

/// GameState JSON 영구 저장 매니저 (테스트 주입 가능)
final class PersistenceManager {
    private let fileURL: URL

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let folder = dir.appendingPathComponent("DigHole2026", isDirectory: true)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            self.fileURL = folder.appendingPathComponent("save_v1.json")
        }
    }

    func save(_ state: GameState) {
        var copy = state
        copy.lastSavedAt = Date()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(copy) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }

    func load() -> GameState? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(GameState.self, from: data)
    }

    func deleteSave() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}
