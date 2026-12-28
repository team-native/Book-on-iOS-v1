import Foundation
import Service

@MainActor
final class HomeViewModel: ObservableObject {
    @Published private(set) var home: HomeData?
    @Published private(set) var notice: Notice?
    @Published private(set) var recommendations: [BookRecommendation] = []
    @Published private(set) var popularBooks: [BookSummary] = []
    @Published private(set) var user: MeUser?
    @Published private(set) var isLoading = false
    @Published private(set) var isHomeLoading = false
    @Published private(set) var isNoticeLoading = false
    @Published private(set) var isRecommendationsLoading = false
    @Published private(set) var isPopularBooksLoading = false
    @Published private(set) var noticeFailed = false
    @Published private(set) var recommendationsFailed = false
    @Published private(set) var popularBooksFailed = false
    @Published private(set) var dlsUnavailable = false
    @Published private(set) var dlsMessage: String?
    @Published private(set) var errorMessage: String?

    private let service: HomeService
    private let booksService: BooksService
    private let meService: MeService

    init(service: HomeService, booksService: BooksService, meService: MeService) {
        self.service = service
        self.booksService = booksService
        self.meService = meService
    }

    var displayedRecommendations: [BookRecommendation] {
        let candidates = recommendations.isEmpty
            ? home?.todayRecommendation.map { [$0] } ?? []
            : recommendations
        var seenIDs = Set<Int>()
        return candidates.filter {
            seenIDs.insert($0.bookId).inserted && hasValidCoverImageURL($0.coverImageUrl)
        }
    }

    var displayedPopularBooks: [BookSummary] {
        let recommendationIDs = Set(displayedRecommendations.map(\.bookId))
        var seenIDs = Set<Int>()
        var seenTitles = Set<String>()
        return popularBooks.filter { book in
            let titleKey = "\(book.title.trimmingCharacters(in: .whitespacesAndNewlines))|\(book.author.trimmingCharacters(in: .whitespacesAndNewlines))"
            return !recommendationIDs.contains(book.bookId)
                && seenIDs.insert(book.bookId).inserted
                && seenTitles.insert(titleKey).inserted
                && hasValidCoverImageURL(book.coverImageUrl)
        }
    }

    func loadForTab() async -> Bool {
        guard !isLoading else { return false }
        await load()
        return errorMessage == nil && !noticeFailed && !recommendationsFailed && !popularBooksFailed
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        noticeFailed = false
        recommendationsFailed = false
        popularBooksFailed = false
        dlsUnavailable = false
        dlsMessage = nil
        errorMessage = nil

        // The home request may wait on DLS. Start independent sections immediately
        // instead of blocking all of them behind that single response.
        async let homeRequest: Void = loadHome()
        async let noticesRequest: Void = loadNotices()
        async let meRequest: Void = loadMe()
        async let recommendationsRequest: Void = loadRecommendations()
        async let popularBooksRequest: Void = loadPopularBooks()
        _ = await (homeRequest, noticesRequest, meRequest, recommendationsRequest, popularBooksRequest)

        // Preserve the existing DLS-unavailable behavior after all requests settle.
        if dlsUnavailable {
            recommendations = []
            popularBooks = []
            recommendationsFailed = true
            popularBooksFailed = true
        }

        isLoading = false
    }

    private func loadMe() async {
        user = try? await meService.fetchMe().user
    }

    private func loadHome() async {
        isHomeLoading = true
        defer { isHomeLoading = false }
        do {
            home = try await service.fetchHome()
            if let dls = home?.externalServices?.dls, dls.isUnavailable {
                dlsUnavailable = true
                dlsMessage = dls.message
            }
        } catch {
            record(error)
        }
    }

    private func loadNotices() async {
        isNoticeLoading = true
        defer { isNoticeLoading = false }
        do {
            notice = try await service.fetchNotices(size: 1).items.first
        } catch {
            noticeFailed = true
        }
    }

    private func loadRecommendations() async {
        isRecommendationsLoading = true
        defer { isRecommendationsLoading = false }
        do {
            recommendations = try await service.fetchTodayRecommendations().items
        } catch {
            recommendationsFailed = true
            updateDlsStatus(from: error)
        }
    }

    private func loadPopularBooks() async {
        isPopularBooksLoading = true
        defer { isPopularBooksLoading = false }
        do {
            popularBooks = Array(try await booksService.fetchBooks(sort: "POPULAR", size: 10).items.prefix(10))
        } catch {
            popularBooksFailed = true
            updateDlsStatus(from: error)
        }
    }

    private func hasValidCoverImageURL(_ urlString: String?) -> Bool {
        guard let urlString,
              let url = URL(string: urlString),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              url.host != nil
        else { return false }

        return true
    }

    private func updateDlsStatus(from error: Error) {
        guard case let NetworkError.server(_, errorCode, message, _) = error,
              let errorCode,
              5021...5025 ~= errorCode
        else { return }
        dlsUnavailable = true
        dlsMessage = message
    }

    private func record(_ error: Error) {
        if errorMessage == nil {
            errorMessage = UserFacingError.message(for: error)
        }
    }
}
