import Foundation

/// 기기 로컬(UserDefaults)에 최근 검색어를 저장한다.
/// 가장 최근 검색어가 맨 앞에 오며, 같은 검색어는 최신 위치로 올리고 최대 개수를 넘으면 오래된 것부터 지운다.
@MainActor
final class RecentSearchStore: ObservableObject {
    nonisolated static let defaultStorageKey = "recentSearchKeywords"
    nonisolated static let defaultMaxCount = 10

    @Published private(set) var keywords: [String]

    private let defaults: UserDefaults
    private let storageKey: String
    private let maxCount: Int

    init(
        defaults: UserDefaults = .standard,
        storageKey: String = RecentSearchStore.defaultStorageKey,
        maxCount: Int = RecentSearchStore.defaultMaxCount
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
        self.maxCount = max(1, maxCount)
        let stored = defaults.stringArray(forKey: storageKey) ?? []
        self.keywords = Array(stored.prefix(self.maxCount))
    }

    func add(_ keyword: String) {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var updated = keywords.filter { $0.compare(trimmed, options: .caseInsensitive) != .orderedSame }
        updated.insert(trimmed, at: 0)
        save(Array(updated.prefix(maxCount)))
    }

    func remove(_ keyword: String) {
        save(keywords.filter { $0 != keyword })
    }

    func removeAll() {
        save([])
    }

    private func save(_ newKeywords: [String]) {
        keywords = newKeywords
        if newKeywords.isEmpty {
            defaults.removeObject(forKey: storageKey)
        } else {
            defaults.set(newKeywords, forKey: storageKey)
        }
    }
}
