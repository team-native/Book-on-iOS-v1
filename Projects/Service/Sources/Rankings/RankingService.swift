import Foundation

public struct ReaderRanking: Decodable, Sendable, Identifiable {
    public let rank: Int
    public let userId: Int
    public let name: String
    public let department: String
    public let profileImageUrl: String?
    public let loanCount: Int
    public var id: Int { userId }
}

public struct ReaderRankingData: Decodable, Sendable {
    public let year: Int
    public let resetPolicy: String
    public let items: [ReaderRanking]
}

public struct RankingService: Sendable {
    private let client: APIClient
    public init(client: APIClient = APIClient()) { self.client = client }

    /// 서버가 허용하는 최대 조회 개수입니다. 이보다 크게 요청해도 서버에서 100으로 제한합니다.
    public static let maximumLimit = 100

    public func fetchReaders(year: Int, limit: Int = RankingService.maximumLimit) async throws -> ReaderRankingData {
        let query = [
            URLQueryItem(name: "year", value: String(year)),
            URLQueryItem(name: "limit", value: String(limit)),
        ]
        return try await client.send(
            APIEndpoint(path: "/rankings/readers", queryItems: query, requiresAuthorization: true),
            as: ReaderRankingData.self
        ).data
    }
}
