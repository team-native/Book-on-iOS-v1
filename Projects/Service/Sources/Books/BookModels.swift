import Foundation

public struct BookSummary: Decodable, Identifiable, Sendable {
    public let bookId: Int
    public let title: String
    public let author: String
    public let publisher: String
    public let category: String
    public let libraryNumber: String
    public let coverImageUrl: String?
    public let totalQuantity: Int
    public let availableQuantity: Int
    public let loanAvailable: Bool
    public let status: String?
    public let isbn: String?
    public let registeredAt: String

    public var id: Int { bookId }

    public init(
        bookId: Int,
        title: String,
        author: String,
        publisher: String,
        category: String,
        libraryNumber: String,
        coverImageUrl: String?,
        totalQuantity: Int,
        availableQuantity: Int,
        loanAvailable: Bool,
        status: String?,
        isbn: String?,
        registeredAt: String
    ) {
        self.bookId = bookId
        self.title = title
        self.author = author
        self.publisher = publisher
        self.category = category
        self.libraryNumber = libraryNumber
        self.coverImageUrl = coverImageUrl
        self.totalQuantity = totalQuantity
        self.availableQuantity = availableQuantity
        self.loanAvailable = loanAvailable
        self.status = status
        self.isbn = isbn
        self.registeredAt = registeredAt
    }
}

public struct BookListData: Decodable, Sendable {
    public let items: [BookSummary]
    public let pagination: Pagination
    public let searchSessionId: String?
}

public struct BehaviorRecommendationData: Decodable, Sendable {
    public let strategy: String
    public let categories: [BehaviorRecommendationCategory]
    public let items: [BehaviorRecommendationBook]
    public let popularKeywords: [PopularSearchKeyword]
}

public struct BehaviorRecommendationCategory: Decodable, Identifiable, Sendable {
    public let categoryId: Int
    public let categoryName: String
    public let score: Int
    public var id: Int { categoryId }
}

public struct BehaviorRecommendationBook: Decodable, Identifiable, Sendable {
    public let bookId: Int
    public let title: String
    public let author: String
    public let publisher: String
    public let libraryNumber: String
    public let categoryId: Int
    public let categoryName: String
    public let favoriteCount: Int
    public var id: Int { bookId }
}

public struct PopularSearchKeyword: Decodable, Identifiable, Sendable {
    public let keyword: String
    public let searchCount: Int
    public var id: String { keyword }
}

public struct PopularSearchKeywordsData: Decodable, Sendable {
    public let items: [PopularSearchKeyword]
    public let periodDays: Int
}

public struct BookCategoryListData: Decodable, Sendable {
    public let items: [BookCategory]
}

public struct BookCategory: Decodable, Identifiable, Sendable {
    public let categoryId: Int
    public let code: String
    public let name: String
    public let bookCount: Int

    public var id: Int { categoryId }
}

public struct BookDetail: Decodable, Identifiable, Sendable {
    public let bookId: Int
    public let title: String
    public let author: String
    public let publisher: String
    public let category: String
    public let libraryNumber: String
    public let coverImageUrl: String?
    public let totalQuantity: Int
    public let availableQuantity: Int
    public let loanAvailable: Bool
    public let status: String?
    public let isbn: String?
    public let registeredAt: String
    public let description: String?
    public let favorite: Bool
    public let locationName: String?
    public let returnPlanDate: String?

    public var id: Int { bookId }
}

public struct FavoriteStatus: Decodable, Sendable {
    public let bookId: Int
    public let favorite: Bool
}

public struct FavoriteBookListData: Decodable, Sendable {
    public let items: [FavoriteBook]
    public let pagination: Pagination
}

public struct FavoriteBook: Decodable, Identifiable, Sendable {
    public let bookId: Int
    public let title: String
    public let author: String
    public let libraryNumber: String
    public let availableQuantity: Int
    public let loanAvailable: Bool
    public let favoritedAt: String

    public var id: Int { bookId }
}
