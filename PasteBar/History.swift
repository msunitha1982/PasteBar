import Foundation

final class History {
    static let shared = History()
    private init() {}

    private(set) var all: [HistoryItem] = []
    private(set) var filtered: [HistoryItem] = []
    private(set) var searchQuery: String = ""

    var maxSize: Int {
        let v = UserDefaults.standard.integer(forKey: "historySize")
        return v > 0 ? v : 200
    }

    // MARK: - Load / Save

    func load() {
        all = Storage.shared.load()
        sort()
        applyFilter()
    }

    func save() {
        Storage.shared.save(all)
    }

    // MARK: - Mutations

    func add(_ item: HistoryItem) {
        // Dedup
        if let existing = all.first(where: { $0.supersedes(item) || item.supersedes($0) }) {
            item.firstCopiedAt  = existing.firstCopiedAt
            item.numberOfCopies = existing.numberOfCopies + 1
            item.pin            = existing.pin
            if item.title.isEmpty { item.title = existing.title }
            all.removeAll { $0.id == existing.id }
        }
        // Trim to make room
        trimUnpinned(to: maxSize - 1)
        all.insert(item, at: 0)
        sort()
        applyFilter()
        save()
        notify()
    }

    func delete(_ item: HistoryItem) {
        all.removeAll { $0.id == item.id }
        applyFilter()
        save()
        notify()
    }

    func clear() {
        all.removeAll { $0.pin == nil }
        applyFilter()
        save()
        notify()
    }

    func clearAll() {
        all.removeAll()
        applyFilter()
        save()
        notify()
    }

    func togglePin(_ item: HistoryItem) {
        guard let i = all.firstIndex(where: { $0.id == item.id }) else { return }
        all[i].pin = all[i].pin == nil ? nextPin() : nil
        sort()
        applyFilter()
        save()
        notify()
    }

    func search(_ query: String) {
        searchQuery = query
        applyFilter()
        notify()
    }

    // MARK: - Helpers

    private func sort() {
        all.sort {
            if ($0.pin != nil) != ($1.pin != nil) { return $0.pin != nil }
            return $0.lastCopiedAt > $1.lastCopiedAt
        }
    }

    private func applyFilter() {
        if searchQuery.isEmpty {
            filtered = all
        } else {
            let q = searchQuery.lowercased()
            filtered = all.filter { $0.title.lowercased().contains(q) }
        }
    }

    private func trimUnpinned(to max: Int) {
        let unpinned = all.filter { $0.pin == nil }
        guard unpinned.count >= max else { return }
        let toRemove = Set(unpinned.suffix(unpinned.count - max + 1).map { $0.id })
        all.removeAll { toRemove.contains($0.id) }
    }

    private func nextPin() -> String {
        let pool = Array("bcdefghijklmnoprstux").map { String($0) }
        let used = Set(all.compactMap { $0.pin })
        return pool.first { !used.contains($0) } ?? "b"
    }

    // MARK: - Change notification

    static let didChange = Notification.Name("History.didChange")
    private func notify() {
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: History.didChange, object: nil)
        }
    }
}
