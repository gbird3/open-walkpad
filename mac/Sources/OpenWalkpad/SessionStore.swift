import Foundation
import PadSession

struct SessionArchive: Codable {
    var saved: [WalkSession]
    var open: WalkSession?
}

enum SessionStore {
    static var fileURL: URL {
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = root.appendingPathComponent("Open Walkpad", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("sessions.json")
    }

    static func load() -> SessionArchive {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let data = try? Data(contentsOf: fileURL),
              let archive = try? decoder.decode(SessionArchive.self, from: data) else {
            return SessionArchive(saved: [], open: nil)
        }
        return archive
    }

    static func save(_ archive: SessionArchive) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(archive) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
