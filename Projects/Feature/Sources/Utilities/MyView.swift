import SwiftUI
import Service

public struct MyView: View {
    private enum Layout {
        static let designWidth: CGFloat = 392
        static let contentWidth: CGFloat = 346
        static let contentLeading: CGFloat = 23
        static let marathonCardHeight: CGFloat = 126
        static let cardCornerRadius: CGFloat = 16
    }

    @Environment(\.scenePhase) private var scenePhase
    private let menuItems = ["비밀번호 변경", "대출 / 반납 내역", "즐겨찾기 목록", "알림 설정", "이용 안내"]
    @State private var showsNotificationSettings = false
    @State private var showsLogoutConfirmation = false
    @State private var showsRead365Link = false
    @State private var showsProfileImageSettings = false
    @StateObject private var marathonViewModel: MarathonViewModel
    private let onSelectTab: (BottomTabBar.Item) -> Void
    private let onShowPasswordReset: () -> Void
    private let onLogout: () -> Void
    private let onShowLoanHistory: () -> Void
    private let onShowFavorites: () -> Void
    private let onShowUsageGuide: () -> Void

    public init(
        marathonService: MarathonService = MarathonService(),
        meService: MeService = MeService(),
        loanService: LoanService = LoanService(),
        read365Service: Read365Service = Read365Service(),
        onSelectTab: @escaping (BottomTabBar.Item) -> Void = { _ in },
        onShowPasswordReset: @escaping () -> Void = {},
        onLogout: @escaping () -> Void = {},
        onShowLoanHistory: @escaping () -> Void = {},
        onShowFavorites: @escaping () -> Void = {},
        onShowUsageGuide: @escaping () -> Void = {}
    ) {
        _marathonViewModel = StateObject(
            wrappedValue: MarathonViewModel(
                service: marathonService,
                meService: meService,
                loanService: loanService,
                read365Service: read365Service
            )
        )
        self.onSelectTab = onSelectTab
        self.onShowPasswordReset = onShowPasswordReset
        self.onLogout = onLogout
        self.onShowLoanHistory = onShowLoanHistory
        self.onShowFavorites = onShowFavorites
        self.onShowUsageGuide = onShowUsageGuide
    }
    public var body: some View {
        GeometryReader { geo in
            let scale = geo.size.width / Layout.designWidth
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("내 서재")
                        .font(FeatureFontFamily.Pretendard.bold.swiftUIFont(size: 16 * scale))
                        .frame(maxWidth: .infinity)
                        .frame(height: 20 * scale)
                        .padding(.bottom, 14 * scale)

                    HStack(spacing: 16 * scale) {
                        ZStack(alignment: .bottomTrailing) {
                            ProfileAvatar(
                                size: 64,
                                scale: scale,
                                imagePath: marathonViewModel.account?.user.profileImageUrl,
                                imageData: marathonViewModel.localProfileImageData
                            )
                            Button(action: { showsProfileImageSettings = true }) {
                                Image(systemName: "pencil")
                                    .font(.system(size: 10 * scale, weight: .bold))
                                    .foregroundColor(.black)
                                    .frame(width: 24 * scale, height: 24 * scale)
                                    .background(Color.white)
                                    .clipShape(Circle())
                                    .shadow(radius: 3 * scale)
                            }
                            .buttonStyle(.plain)
                        }
                        VStack(alignment: .leading, spacing: 5 * scale) {
                            Text("\(profileName) 님")
                                .font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 22 * scale))
                            Text(profileDetail)
                                .font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 12 * scale))
                                .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                        }
                    }
                    .frame(height: 64 * scale)

                    ProfileStatsCard(stats: profileStats, scale: scale)
                        .frame(width: Layout.contentWidth * scale)
                        .padding(.top, 16 * scale)

                    marathonCard(scale: scale)
                        .padding(.top, 24 * scale)

                    VStack(spacing: 0) {
                        ForEach(menuItems, id: \.self) { item in
                            NavigationMenuRow(title: item, scale: scale, action: {
                                if item == "비밀번호 변경" { onShowPasswordReset() }
                                if item == "알림 설정" { showsNotificationSettings = true }
                                if item == "대출 / 반납 내역" { onShowLoanHistory() }
                                if item == "즐겨찾기 목록" { onShowFavorites() }
                                if item == "이용 안내" { onShowUsageGuide() }
                            })
                            Divider()
                        }
                        NavigationMenuRow(
                            title: "로그아웃",
                            isDestructive: true,
                            scale: scale,
                            action: { showsLogoutConfirmation = true }
                        )
                    }
                    .frame(width: Layout.contentWidth * scale)
                    .padding(.top, 12 * scale)
                }
                .padding(.horizontal, Layout.contentLeading * scale)
                .padding(.top, 15 * scale)
                .padding(.bottom, 16 * scale)
                .frame(width: geo.size.width, alignment: .topLeading)
            }
            .background(Color.white.ignoresSafeArea())
        }
        .task { await marathonViewModel.load() }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task { await marathonViewModel.load() }
        }
        .sheet(isPresented: $showsNotificationSettings) { NotificationSettingsView() }
        .sheet(isPresented: $showsProfileImageSettings) {
            ProfileImageSettingsView(
                profileImagePath: marathonViewModel.account?.user.profileImageUrl,
                isSubmitting: marathonViewModel.isUpdatingProfileImage,
                errorMessage: marathonViewModel.profileImageError,
                onUpload: { data, contentType in
                    await marathonViewModel.uploadProfileImage(data: data, contentType: contentType)
                },
                onDelete: {
                    await marathonViewModel.deleteProfileImage()
                }
            )
        }
        .fullScreenCover(isPresented: $showsRead365Link) {
            Read365LinkView(
                isSubmitting: marathonViewModel.isLinkingRead365,
                serverError: marathonViewModel.read365LinkError,
                onBack: { showsRead365Link = false },
                onLink: { id, password in
                    Task {
                        if await marathonViewModel.linkRead365(id: id, password: password) {
                            showsRead365Link = false
                        }
                    }
                }
            )
        }
        .alert("로그아웃하시겠어요?", isPresented: $showsLogoutConfirmation) {
            Button("취소", role: .cancel) {}
            Button("로그아웃", role: .destructive, action: onLogout)
        }
    }
}

extension MyView {
    private func marathonCard(scale: CGFloat) -> some View {
        let activeMarathon = marathonViewModel.marathon?.marathons.first
        let targetPage = Int(activeMarathon?.course?.completeDistance ?? "") ?? 0
        let currentPage = activeMarathon?.myTotalPage ?? 0
        let progress = targetPage > 0 ? min(Double(currentPage) / Double(targetPage), 1) : 0
        let isLinked = marathonViewModel.marathon?.activeCount ?? 0 > 0

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6 * scale) {
                FeatureAsset.Image.readingMarathonLogo.swiftUIImage
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20 * scale, height: 20 * scale)
                    .padding(7 * scale)
                    .background(FeatureAsset.Color.buttonColor.swiftUIColor.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 10 * scale))

                Text("2026 독서마라톤")
                    .font(FeatureFontFamily.Pretendard.bold.swiftUIFont(size: 14 * scale))
                    .foregroundColor(FeatureAsset.Color.textPrimary.swiftUIColor)

                Spacer()

                if marathonViewModel.isLoading {
                    ProgressView().scaleEffect(0.8)
                } else if isLinked {
                    Text("연동됨")
                        .font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 11 * scale))
                        .foregroundColor(FeatureAsset.Color.buttonColor.swiftUIColor)
                        .padding(.horizontal, 10 * scale)
                        .frame(height: 28 * scale)
                        .background(FeatureAsset.Color.buttonColor.swiftUIColor.opacity(0.12))
                        .clipShape(Capsule())
                } else {
                    Button("연동하기") {
                        showsRead365Link = true
                    }
                    .font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 11 * scale))
                    .foregroundColor(.white)
                    .padding(.horizontal, 11 * scale)
                    .frame(height: 28 * scale)
                    .background(FeatureAsset.Color.buttonColor.swiftUIColor)
                    .clipShape(Capsule())
                    .buttonStyle(.plain)
                }
            }
            .frame(height: 34 * scale)

            if isLinked {
                HStack {
                    Text("\(activeMarathon?.course?.courseName ?? "진행 중") · \(currentPage) / \(targetPage)쪽")
                    Spacer()
                    Text("\(Int(progress * 100))%")
                        .foregroundColor(FeatureAsset.Color.buttonColor.swiftUIColor)
                }
                .font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 12 * scale))
                .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                .padding(.top, 8 * scale)

                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(red: 217/255, green: 217/255, blue: 217/255))
                        Capsule()
                            .fill(FeatureAsset.Color.buttonColor.swiftUIColor)
                            .frame(width: proxy.size.width * progress)
                    }
                }
                .frame(height: 8 * scale)
                .padding(.top, 9 * scale)

                Text("완주까지 \(max(targetPage - currentPage, 0))쪽 남았어요")
                    .font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 12 * scale))
                    .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                    .padding(.top, 8 * scale)
            } else {
                Text(marathonViewModel.errorMessage ?? "아직 연동하지 않았어요")
                    .font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 12 * scale))
                    .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                    .padding(.top, 8 * scale)

                Capsule()
                    .fill(Color(red: 217/255, green: 217/255, blue: 217/255))
                    .frame(height: 8 * scale)
                    .padding(.top, 9 * scale)

                Text("토글을 켜면 독서마라톤 계정을 연동할 수 있어요")
                    .font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 12 * scale))
                    .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                    .padding(.top, 8 * scale)
            }
        }
        .padding(.horizontal, 16 * scale)
        .padding(.vertical, 13 * scale)
        .frame(width: Layout.contentWidth * scale, height: Layout.marathonCardHeight * scale, alignment: .topLeading)
        .background(Color(red: 244/255, green: 250/255, blue: 235/255))
        .overlay(
            RoundedRectangle(cornerRadius: Layout.cardCornerRadius * scale)
                .stroke(FeatureAsset.Color.buttonColor.swiftUIColor.opacity(0.28), lineWidth: scale)
        )
        .clipShape(RoundedRectangle(cornerRadius: Layout.cardCornerRadius * scale))
    }

    private var profileDetail: String {
        if let department = marathonViewModel.account?.user.department { return department }
        let profile = marathonViewModel.myInfo?.profile
        let grade = profile?.memGrade.map { "\($0)학년" }
        let schoolClass = profile?.memClass.map { "\($0)반" }
        return [grade, schoolClass].compactMap { $0 }.joined(separator: " · ")
    }

    private var profileName: String {
        marathonViewModel.account?.user.name ?? marathonViewModel.myInfo?.profile.name ?? "사용자"
    }

    private var profileStats: [(String, String)] {
        let summary = marathonViewModel.account?.loanSummary
        let currentLoans = marathonViewModel.currentLoans
        let dueSoonCount = currentLoans?.filter { (0...3).contains($0.dDay) }.count
            ?? marathonViewModel.account?.currentLoans.filter { (0...3).contains($0.dDay) }.count
            ?? 0
        return [
            ("대출 중", "\(currentLoans?.count ?? summary?.currentLoanCount ?? 0)권"),
            ("반납 임박", "\(dueSoonCount)권"),
            ("누적 대출", "\(marathonViewModel.totalLoanCount)권"),
        ]
    }
}

struct MyView_Previews: PreviewProvider { static var previews: some View { MyView().previewDevice("iPhone 16") } }
