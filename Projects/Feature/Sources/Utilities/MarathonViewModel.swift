import SwiftUI
import Service

private enum ProfileImageUploadError: LocalizedError {
    case missingImageURL

    var errorDescription: String? {
        "서버에서 프로필 이미지 주소를 받지 못했습니다."
    }
}

private enum LocalProfileImageStore {
    static func load(userId: Int) -> Data? {
        try? Data(contentsOf: fileURL(userId: userId))
    }

    static func save(_ data: Data, userId: Int) throws {
        let directory = fileURL(userId: userId).deletingLastPathComponent()
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        try data.write(to: fileURL(userId: userId), options: .atomic)
    }

    static func delete(userId: Int) {
        try? FileManager.default.removeItem(at: fileURL(userId: userId))
    }

    private static func fileURL(userId: Int) -> URL {
        let baseDirectory = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0]
        return baseDirectory
            .appendingPathComponent("BookOn/ProfileImages", isDirectory: true)
            .appendingPathComponent("profile-\(userId).jpg")
    }
}

@MainActor
final class MarathonViewModel: ObservableObject {
    @Published private(set) var marathon: MarathonData?
    @Published private(set) var myInfo: Read365MyInfo?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var account: MeData?
    @Published private(set) var currentLoans: [CurrentLoan]?
    @Published private(set) var totalLoanCount = 0
    @Published private(set) var isLinkingRead365 = false
    @Published private(set) var read365LinkError: String?
    @Published private(set) var isUpdatingProfileImage = false
    @Published private(set) var profileImageError: String?
    @Published private(set) var localProfileImageData: Data?

    private let service: MarathonService
    private let meService: MeService
    private let loanService: LoanService
    private let read365Service: Read365Service

    init(service: MarathonService, meService: MeService, loanService: LoanService, read365Service: Read365Service) {
        self.service = service
        self.meService = meService
        self.loanService = loanService
        self.read365Service = read365Service
    }

    func load() async {
        guard !isLoading else { return }
        #if DEBUG
        if ReadingDemo.enabled {
            marathon = ReadingDemo.marathon
            currentLoans = [ReadingDemo.currentLoan]
            totalLoanCount = ReadingDemo.history.count
            if let profile = try? await meService.fetchMe() {
                account = profile
                updateLocalImage()
            }
            return
        }
        #endif
        isLoading = true
        errorMessage = nil

        do {
            account = try await meService.fetchMe()
            updateLocalImage()
            _ = try? await read365Service.extendSession()
            async let marathonRequest = try? service.fetchMarathon()
            async let myInfoRequest = try? service.fetchMyInfo()
            async let currentLoansRequest = try? loanService.fetchCurrentLoans()
            async let loanHistoryRequest = try? loanService.fetchHistory(status: "ALL", page: 1, size: 1)
            marathon = await marathonRequest
            myInfo = await myInfoRequest
            currentLoans = await currentLoansRequest
            totalLoanCount = await loanHistoryRequest?.pagination.totalCount ?? 0
        } catch {
            errorMessage = UserFacingError.message(for: error)
        }
        isLoading = false
    }

    private func updateLocalImage() {
        if let user = account?.user, user.profileImageUrl != nil {
            localProfileImageData = LocalProfileImageStore.load(userId: user.userId)
        } else if let userId = account?.user.userId {
            LocalProfileImageStore.delete(userId: userId)
            localProfileImageData = nil
        }
    }

    func linkRead365(id: String, password: String) async -> Bool {
        guard !isLinkingRead365 else { return false }
        isLinkingRead365 = true
        read365LinkError = nil
        defer { isLinkingRead365 = false }

        do {
            _ = try await read365Service.login(id: id, password: password)
            async let marathonRequest = service.fetchMarathon()
            async let myInfoRequest = service.fetchMyInfo()
            marathon = try await marathonRequest
            myInfo = try await myInfoRequest
            return true
        } catch {
            read365LinkError = UserFacingError.message(for: error)
            return false
        }
    }

    func uploadProfileImage(data: Data, contentType: String) async -> Bool {
        guard !isUpdatingProfileImage else { return false }
        isUpdatingProfileImage = true
        profileImageError = nil
        do {
            let uploaded = try await meService.uploadProfileImage(data: data, contentType: contentType)
            guard uploaded.profileImageUrl != nil else {
                throw ProfileImageUploadError.missingImageURL
            }
            localProfileImageData = data
            if let userId = account?.user.userId {
                try LocalProfileImageStore.save(data, userId: userId)
            }
            if let imagePath = uploaded.profileImageUrl,
               let imageURL = resolvedProfileImageURL(imagePath),
               let image = UIImage(data: data) {
                ProfileImageCache.shared.store(image, for: imageURL)
            }
            account = try await meService.fetchMe()
            isUpdatingProfileImage = false
            return true
        } catch {
            profileImageError = UserFacingError.message(for: error)
            isUpdatingProfileImage = false
            return false
        }
    }

    func deleteProfileImage() async -> Bool {
        guard !isUpdatingProfileImage else { return false }
        isUpdatingProfileImage = true
        profileImageError = nil
        do {
            _ = try await meService.deleteProfileImage()
            if let userId = account?.user.userId {
                LocalProfileImageStore.delete(userId: userId)
            }
            ProfileImageCache.shared.removeAll()
            localProfileImageData = nil
            account = try await meService.fetchMe()
            isUpdatingProfileImage = false
            return true
        } catch {
            profileImageError = UserFacingError.message(for: error)
            isUpdatingProfileImage = false
            return false
        }
    }

    private func resolvedProfileImageURL(_ imagePath: String) -> URL? {
        if let absoluteURL = URL(string: imagePath), absoluteURL.scheme != nil {
            return absoluteURL
        }
        return URL(string: imagePath, relativeTo: APIConfiguration.baseURL)?.absoluteURL
    }
}
