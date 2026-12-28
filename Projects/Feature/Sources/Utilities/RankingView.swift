import SwiftUI
import Service

@MainActor
private final class RankingViewModel: ObservableObject {
    @Published var data: ReaderRankingData?
    @Published var isLoading = false
    @Published var errorMessage: String?
    private let service: RankingService

    init(service: RankingService) { self.service = service }

    func load() async {
        #if DEBUG
        if ReadingDemo.enabled {
            data = ReadingDemo.ranking
            return
        }
        #endif
        guard !isLoading else { return }
        isLoading = true; errorMessage = nil
        do {
            data = try await service.fetchReaders(year: Calendar.current.component(.year, from: Date()))
        } catch { errorMessage = UserFacingError.message(for: error) }
        isLoading = false
    }
}

public struct RankingView: View {
    @StateObject private var viewModel: RankingViewModel
    @State private var selectedPlayer: ReaderRanking?
    private let onSelectTab: (BottomTabBar.Item) -> Void

    public init(
        service: RankingService = RankingService(),
        onSelectTab: @escaping (BottomTabBar.Item) -> Void = { _ in }
    ) {
        _viewModel = StateObject(wrappedValue: RankingViewModel(service: service))
        self.onSelectTab = onSelectTab
    }

    public var body: some View {
        GeometryReader { geo in
            let scale = geo.size.width / 392
            ZStack(alignment: .topLeading) {
                Color.white.ignoresSafeArea()
                Text("다독왕 랭킹").font(FeatureFontFamily.Pretendard.bold.swiftUIFont(size: 28 * scale)).offset(x: 26 * scale, y: 10 * scale)
                Text("\(String(viewModel.data?.year ?? Calendar.current.component(.year, from: Date())))년 · 대출 권수 기준 · 매년 1월 1일 초기화")
                    .font(FeatureFontFamily.Pretendard.medium.swiftUIFont(size: 14 * scale))
                    .foregroundColor(Color(red: 154/255, green: 154/255, blue: 161/255)).offset(x: 26 * scale, y: 51 * scale)

                if viewModel.isLoading && viewModel.data == nil {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = viewModel.errorMessage, viewModel.data == nil {
                    VStack(spacing: 12) {
                        Text(error).multilineTextAlignment(.center)
                        Button("재시도") { Task { await viewModel.load() } }
                    }.frame(width: geo.size.width, height: geo.size.height)
                } else if let data = viewModel.data, data.items.isEmpty {
                    VStack(spacing: 12 * scale) {
                        Image(systemName: "books.vertical")
                            .font(.system(size: 44 * scale, weight: .light))
                        Text("표시할 랭킹이 아직 없어요")
                            .font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 16 * scale))
                        Text("대출 기록이 등록되면 여기에 표시됩니다.")
                            .font(FeatureFontFamily.Pretendard.medium.swiftUIFont(size: 12 * scale))
                    }
                    .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                    .frame(width: geo.size.width, height: geo.size.height)
                } else if viewModel.data != nil {
                    podium(scale: scale).offset(x: 28 * scale, y: 107 * scale)
                    // 목록 높이를 남은 세로 공간에 맞춰 작은 화면에서도 탭바 위에서 끝나게 합니다.
                    rankingList(
                        scale: scale,
                        height: max(120 * scale, geo.size.height - (347 + 16) * scale)
                    )
                    .offset(x: 25 * scale, y: 347 * scale)
                }
            }
        }
        .tabTask {
            await viewModel.load()
            return viewModel.errorMessage == nil
        }
        .sheet(item: $selectedPlayer) { playerProfile($0) }
    }

    private func podium(scale: CGFloat) -> some View {
        let items = viewModel.data?.items ?? []
        let maximumLoanCount = max(items.prefix(3).map(\.loanCount).max() ?? 1, 1)
        return ZStack(alignment: .bottomLeading) {
            if let second = items.first(where: { $0.rank == 2 }) {
                podiumPerson(second, maximumLoanCount: maximumLoanCount, scale: scale).offset(x: 0)
            }
            if let first = items.first(where: { $0.rank == 1 }) {
                podiumPerson(first, maximumLoanCount: maximumLoanCount, scale: scale).offset(x: 116 * scale)
            }
            if let third = items.first(where: { $0.rank == 3 }) {
                podiumPerson(third, maximumLoanCount: maximumLoanCount, scale: scale).offset(x: 232 * scale)
            }
        }.frame(width: 332 * scale, height: 222 * scale, alignment: .bottomLeading)
    }

    private func podiumPerson(
        _ player: ReaderRanking,
        maximumLoanCount: Int,
        scale: CGFloat
    ) -> some View {
        let isFirst = player.rank == 1
        let ratio = CGFloat(player.loanCount) / CGFloat(maximumLoanCount)
        let targetHeight = max(42, 96 * ratio)
        let podiumColor = isFirst
            ? FeatureAsset.Color.buttonColor.swiftUIColor
            : Color(red: 184 / 255, green: 206 / 255, blue: 157 / 255)

        return Button { selectedPlayer = player } label: {
            VStack(spacing: 3 * scale) {
                ProfileAvatar(
                    size: isFirst ? 64 : 52,
                    scale: scale,
                    imagePath: player.profileImageUrl
                )
                Text(player.name).font(FeatureFontFamily.Pretendard.bold.swiftUIFont(size: 14 * scale))
                Text("\(player.loanCount)권")
                    .font(FeatureFontFamily.Pretendard.medium.swiftUIFont(size: 12 * scale))
                    .foregroundColor(isFirst ? FeatureAsset.Color.buttonColor.swiftUIColor : FeatureAsset.Color.textDescription.swiftUIColor)
                Spacer(minLength: 10 * scale)
                PodiumStep(rank: player.rank, color: podiumColor, height: targetHeight * scale, scale: scale)
            }.frame(width: 100 * scale)
        }.buttonStyle(.plain)
    }

    private func rankingList(scale: CGFloat, height: CGFloat) -> some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach((viewModel.data?.items ?? []).filter { $0.rank > 3 }) { player in
                    RankingListRow(
                        rank: player.rank,
                        name: player.name,
                        detail: player.department,
                        count: "\(player.loanCount)권",
                        profileImagePath: player.profileImageUrl,
                        scale: scale,
                        action: { selectedPlayer = player }
                    )
                    .padding(.horizontal, 16 * scale)
                    Divider().padding(.horizontal, 21 * scale)
                }
            }
        }
        .frame(width: 342 * scale, height: height)
        .background(Color.white).clipShape(RoundedRectangle(cornerRadius: 16 * scale))
        .shadow(color: .black.opacity(0.15), radius: 8 * scale, x: scale, y: scale)
    }

    private func playerProfile(_ player: ReaderRanking) -> some View {
        NavigationStack {
            VStack(spacing: 18) {
                ProfileAvatar(size: 88, imagePath: player.profileImageUrl)
                Text(player.name).font(FeatureFontFamily.Pretendard.bold.swiftUIFont(size: 24))
                Text(player.department).foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                Text("연간 대출 \(player.loanCount)권").foregroundColor(FeatureAsset.Color.buttonColor.swiftUIColor)
            }
            .navigationTitle("프로필").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("닫기") { selectedPlayer = nil } } }
        }
    }
}

private struct PodiumStep: View {
    let rank: Int
    let color: Color
    let height: CGFloat
    let scale: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false

    var body: some View {
        RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
            .fill(color.opacity(rank == 1 ? 0.34 : 0.26))
            .frame(width: 100 * scale, height: height)
            .overlay(alignment: .top) {
                Text("\(rank)")
                    .font(FeatureFontFamily.Pretendard.bold.swiftUIFont(size: 20 * scale))
                    .padding(.top, 10 * scale)
            }
            .offset(y: revealed || reduceMotion ? 0 : height)
            .clipped()
            .onAppear {
                guard !revealed else { return }
                let delay = Double(3 - rank) * 0.06
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.32).delay(delay)) {
                    revealed = true
                }
            }
    }
}

struct RankingView_Previews: PreviewProvider { static var previews: some View { RankingView().previewDevice("iPhone 16") } }
