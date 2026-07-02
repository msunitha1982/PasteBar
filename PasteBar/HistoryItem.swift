import AppKit

// MARK: - HistoryItem

final class HistoryItem: Codable {
    var id: UUID
    var application: String?
    var firstCopiedAt: Date
    var lastCopiedAt: Date
    var numberOfCopies: Int
    var pin: String?
    var title: String
    var contents: [ItemContent]

    init(contents: [ItemContent]) {
        self.id = UUID()
        self.firstCopiedAt = Date()
        self.lastCopiedAt  = Date()
        self.numberOfCopies = 1
        self.title = ""
        self.contents = contents
        self.pin = nil
    }

    // MARK: Computed

    var text: String? {
        guard let data = firstData(types: [NSPasteboard.PasteboardType.string.rawValue]) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    var image: NSImage? {
        let types = [NSPasteboard.PasteboardType.tiff.rawValue,
                     NSPasteboard.PasteboardType.png.rawValue]
        guard let data = firstData(types: types) else { return nil }
        return NSImage(data: data)
    }

    var fileURLs: [URL] {
        contents
            .filter { $0.type == NSPasteboard.PasteboardType.fileURL.rawValue }
            .compactMap { $0.data }
            .compactMap { URL(dataRepresentation: $0, relativeTo: nil, isAbsolute: true) }
    }

    var displayTitle: String {
        if !fileURLs.isEmpty {
            return fileURLs.compactMap { $0.path }.joined(separator: "\n")
        }
        return text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? title
    }

    func buildTitle() -> String {
        var t = displayTitle
        if t.isEmpty { return image != nil ? "(image)" : "(empty)" }
        if t.count > 200 { t = String(t.prefix(200)) }
        t = t.components(separatedBy: .newlines).joined(separator: " ⏎ ")
        return t
    }

    /// True if self contains all unique content of other (for dedup)
    func supersedes(_ other: HistoryItem) -> Bool {
        let significant = other.contents.filter { !Self.transient.contains($0.type) }
        return significant.allSatisfy { oc in
            contents.contains { $0.type == oc.type && $0.data == oc.data }
        }
    }

    private static let transient: Set<String> = [
        "org.pastebar.fromApp"
    ]

    private func firstData(types: [String]) -> Data? {
        contents.first { types.contains($0.type) }?.data
    }
}

// MARK: - ItemContent

struct ItemContent: Codable {
    let type: String
    let data: Data?
}
