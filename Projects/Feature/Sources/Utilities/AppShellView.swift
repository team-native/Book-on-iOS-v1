import SwiftUI

/// 로그인 이후 화면 전환과 back stack을 한곳에서 관리하는 앱의 메인 컨테이너입니다.
public struct AppShellView: View {
    private enum Route: Hashable {
        case search
        case notifications
        case notices
        case loanHistory
        case favorites
        case usageGuide
        case passwordReset
        case newArrivals
        case recommendations
        case bookDetail(Int, String? = nil)

        var usesSystemBackButton: Bool {
            switch self {
            case .recommendations:
                return true
            default:
                return false
            }
        }
    }

    @State private var selectedTab: BottomTabBar.Item = .home
    @State private var visitedTabs: Set<BottomTabBar.Item> = [.home]
    @State private var navigationPath: [Route] = []
    private let onLogout: () -> Void

    public init(onLogout: @escaping () -> Void = {}) {
        self.onLogout = onLogout
    }

    public var body: some View {
        NavigationStack(path: $navigationPath) {
            GeometryReader { geometry in
                let scale = geometry.size.width / 392

                ZStack {
                    ForEach(BottomTabBar.Item.allCases, id: \.self) { item in
                        if visitedTabs.contains(item) {
                            tabContent(item)
                                .environment(\.isActiveTab, item == selectedTab)
                                .opacity(item == selectedTab ? 1 : 0)
                                .allowsHitTesting(item == selectedTab)
                                .accessibilityHidden(item != selectedTab)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    BottomTabBar(selected: selectedTab, scale: scale, action: selectTab)
                        .frame(maxWidth: .infinity)
                        .background(Color.white.ignoresSafeArea(edges: .bottom))
                }
            }
            .navigationDestination(for: Route.self) { route in
                destinationView(for: route)
                    .toolbar(route.usesSystemBackButton ? .visible : .hidden, for: .navigationBar)
                    .navigationBarBackButtonHidden(!route.usesSystemBackButton)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .background(Color.white.ignoresSafeArea())
        .onReceive(NotificationCenter.default.publisher(for: .bookOnPushNotificationRoute)) { notification in
            guard let route = notification.object as? PushNotificationRoute else { return }
            navigationPath = [appRoute(for: route)]
        }
    }

    @ViewBuilder
    private func tabContent(_ item: BottomTabBar.Item) -> some View {
        switch item {
        case .home:
            MainHomeView(
                onSelectTab: selectTab,
                onShowSearch: { push(.search) },
                onShowNotifications: { push(.notifications) },
                onShowNotices: { push(.notices) },
                onShowRecommendations: { push(.recommendations) },
                onShowBookDetail: showBookDetail
            )
        case .ranking:
            RankingView(onSelectTab: selectTab)
        case .library:
            LibraryView(
                onSelectTab: selectTab,
                onShowBookDetail: showBookDetail
            )
        case .my:
            MyView(
                onSelectTab: selectTab,
                onShowPasswordReset: { push(.passwordReset) },
                onLogout: onLogout,
                onShowLoanHistory: { push(.loanHistory) },
                onShowFavorites: { push(.favorites) },
                onShowUsageGuide: { push(.usageGuide) }
            )
        }
    }

    @ViewBuilder
    private func destinationView(for route: Route) -> some View {
        switch route {
        case .search:
            SearchView(
                onShowBookDetail: showBookDetail,
                showsDismissButton: true,
                onDismiss: popRoute
            )
        case .notifications:
            NotificationInboxView(
                onDismiss: popRoute,
                onSelectRoute: { navigationPath.append(appRoute(for: $0)) }
            )
        case .notices:
            NoticeListView(onBack: popRoute)
        case .loanHistory:
            LoanHistoryView(onBack: popRoute)
        case .favorites:
            FavoritesView(onBack: popRoute, onShowBookDetail: showBookDetail)
        case .usageGuide:
            UsageGuideView(onBack: popRoute)
        case .passwordReset:
            PasswordResetView(
                onBack: popRoute,
                onCompleted: popRoute,
                exitsToPreviousScreenOnBack: true
            )
        case .newArrivals:
            NewArrivalsView(
                showsDismissButton: true,
                onDismiss: popRoute,
                onShowBookDetail: showBookDetail
            )
        case .recommendations:
            TodayRecommendationsView(onShowBookDetail: showBookDetail)
        case let .bookDetail(bookId, searchSessionId):
            BookDetailView(bookId: bookId, searchSessionId: searchSessionId, onBack: popRoute)
        }
    }

    private func selectTab(_ item: BottomTabBar.Item) {
        guard item != selectedTab else { return }
        visitedTabs.insert(item)
        selectedTab = item
    }

    private func push(_ route: Route) {
        navigationPath.append(route)
    }

    private func popRoute() {
        guard !navigationPath.isEmpty else { return }
        navigationPath.removeLast()
    }

    private func showBookDetail(_ bookId: Int) {
        showBookDetail(bookId, searchSessionId: nil)
    }

    private func showBookDetail(_ bookId: Int, searchSessionId: String?) {
        push(.bookDetail(bookId, searchSessionId))
    }

    private func appRoute(for route: PushNotificationRoute) -> Route {
        switch route {
        case .loanHistory:
            return .loanHistory
        case .notices:
            return .notices
        case .newArrivals:
            return .newArrivals
        case let .bookDetail(bookId):
            return .bookDetail(bookId)
        }
    }
}

struct AppShellView_Previews: PreviewProvider {
    static var previews: some View {
        AppShellView().previewDevice("iPhone 16")
    }
}

private struct ActiveTabKey: EnvironmentKey {
    static let defaultValue = true
}

private extension EnvironmentValues {
    var isActiveTab: Bool {
        get { self[ActiveTabKey.self] }
        set { self[ActiveTabKey.self] = newValue }
    }
}

extension View {
    func tabTask(refreshOnForeground: Bool = false, load: @escaping @MainActor () async -> Bool) -> some View {
        modifier(TabRefresh(refreshOnForeground: refreshOnForeground, load: load))
    }
}

private struct TabRefresh: ViewModifier {
    @Environment(\.isActiveTab) private var isActive
    @Environment(\.scenePhase) private var scenePhase
    @State private var lastSuccess: Date?
    @State private var requestID = UUID()
    @State private var loading = false
    let refreshOnForeground: Bool
    let load: @MainActor () async -> Bool

    func body(content: Content) -> some View {
        content
            .onChange(of: isActive) { active in
                if active && !loading { requestID = UUID() }
            }
            .onChange(of: scenePhase) { phase in
                if refreshOnForeground && phase == .active && isActive && !loading {
                    lastSuccess = nil
                    requestID = UUID()
                }
            }
            .task(id: requestID) {
                guard isActive, !loading else { return }
                if let lastSuccess, Date().timeIntervalSince(lastSuccess) < 60 { return }
                loading = true
                defer { loading = false }
                if await load(), !Task.isCancelled { lastSuccess = Date() }
            }
    }
}
