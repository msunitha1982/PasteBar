import Foundation

final class Storage {
    static let shared = Storage()

    private let url: URL = {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = support.appendingPathComponent("PasteBar")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("history.json")
    }()

    private let enc: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    private let dec: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private init() {}

    func load() -> [HistoryItem] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? dec.decode([HistoryItem].self, from: data)) ?? []
    }

    func save(_ items: [HistoryItem]) {
        guard let data = try? enc.encode(items) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
