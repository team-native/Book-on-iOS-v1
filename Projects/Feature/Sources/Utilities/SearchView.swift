import SwiftUI
import Service

public struct SearchView: View {
    @State private var query: String
    @State private var didSearch: Bool
    @State private var showsEmptyQueryAlert = false
    @StateObject private var viewModel: SearchBooksViewModel
    @StateObject private var recentSearches: RecentSearchStore
    private let onShowBookDetail: (Int) -> Void
    private let showsDismissButton: Bool
    private let onDismiss: () -> Void

    public init(initialQuery: String = "", booksService: BooksService = BooksService(), onShowBookDetail: @escaping (Int) -> Void = { _ in }, showsDismissButton: Bool = false, onDismiss: @escaping () -> Void = {}) {
        let value = initialQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        _query = State(initialValue: value); _didSearch = State(initialValue: !value.isEmpty)
        _viewModel = StateObject(wrappedValue: SearchBooksViewModel(service: booksService))
        _recentSearches = StateObject(wrappedValue: RecentSearchStore())
        self.onShowBookDetail = onShowBookDetail; self.showsDismissButton = showsDismissButton; self.onDismiss = onDismiss
    }

    public var body: some View {
        GeometryReader { geo in
            let scale = geo.size.width / 392
            let contentHeight = max(0, geo.size.height - 148 * scale)
            ZStack(alignment: .topLeading) {
                Text("검색").font(FeatureFontFamily.Pretendard.bold.swiftUIFont(size: 28 * scale)).offset(x: 23 * scale, y: 4 * scale)
                if showsDismissButton { AppBackButton(scale: scale, action: onDismiss).offset(x: 330 * scale, y: 4 * scale) }
                BookSearchField(text: $query, width: 344, scale: scale, onSubmit: performSearch, onClear: query.isEmpty ? nil : { query = ""; didSearch = false }, onSearch: performSearch)
                    .offset(x: 24 * scale, y: 65 * scale)
                content(scale: scale, availableHeight: contentHeight).offset(x: 24 * scale, y: 132 * scale)
            }
        }
        .background(Color.white.ignoresSafeArea())
        .task {
            guard didSearch else { return }
            recentSearches.add(query)
            await viewModel.search(query)
        }
        .alert("검색할 자료명을 입력해주세요.", isPresented: $showsEmptyQueryAlert) {
            Button("확인", role: .cancel) {}
        }
    }

    @ViewBuilder private func content(scale: CGFloat, availableHeight: CGFloat) -> some View {
        if viewModel.isLoading && viewModel.books.isEmpty { ProgressView().frame(width: 344 * scale).padding(.top, 150 * scale) }
        else if let error = viewModel.errorMessage { VStack(spacing: 12) { Text(error); Button("재시도", action: performSearch) }.frame(width: 344 * scale).padding(.top, 120 * scale) }
        else if didSearch && !viewModel.books.isEmpty {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16 * scale) {
                    Text("‘\(query)’ 검색 결과 \(viewModel.books.count)건").font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 12 * scale)).foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                    ForEach(viewModel.books) { book in
                        SearchBookRow(book: book, scale: scale) { onShowBookDetail(book.bookId) }
                            .onAppear { Task { await viewModel.loadMoreIfNeeded(currentBook: book) } }
                    }
                }.padding(.bottom, 40 * scale)
            }.frame(width: 344 * scale, height: availableHeight)
        } else if !didSearch && !recentSearches.keywords.isEmpty {
            recentSearchList(scale: scale, availableHeight: availableHeight)
        } else { emptyState(scale: scale) }
    }

    private func recentSearchList(scale: CGFloat, availableHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            HStack {
                Text("최근 검색어")
                    .font(FeatureFontFamily.Pretendard.bold.swiftUIFont(size: 15 * scale))
                    .foregroundColor(FeatureAsset.Color.textPrimary.swiftUIColor)
                Spacer()
                Button("전체 삭제") { recentSearches.removeAll() }
                    .font(FeatureFontFamily.Pretendard.medium.swiftUIFont(size: 12 * scale))
                    .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                    .buttonStyle(.plain)
                    .accessibilityLabel("최근 검색어 전체 삭제")
            }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(recentSearches.keywords, id: \.self) { keyword in
                        RecentSearchRow(
                            keyword: keyword,
                            scale: scale,
                            onSelect: { search(keyword) },
                            onDelete: { recentSearches.remove(keyword) }
                        )
                    }
                }.padding(.bottom, 40 * scale)
            }
        }
        .frame(width: 344 * scale, height: availableHeight, alignment: .top)
    }

    private func search(_ keyword: String) {
        query = keyword
        performSearch()
    }

    private func performSearch() {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else {
            didSearch = false
            showsEmptyQueryAlert = true
            return
        }
        query = keyword
        didSearch = true
        recentSearches.add(keyword)
        Task { await viewModel.search(keyword) }
    }

    private func emptyState(scale: CGFloat) -> some View {
        VStack(spacing: 16 * scale) { Image(systemName: "book.closed").font(.system(size: 62 * scale, weight: .thin)); Text(didSearch ? "검색된 책이 없어요\n다른 검색어를 입력해보세요" : "책 제목을 검색해보세요").multilineTextAlignment(.center) }
            .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor).frame(width: 344 * scale).padding(.top, 150 * scale)
    }
}

private struct RecentSearchRow: View {
    let keyword: String; let scale: CGFloat; let onSelect: () -> Void; let onDelete: () -> Void
    var body: some View {
        HStack(spacing: 10 * scale) {
            Button(action: onSelect) {
                HStack(spacing: 10 * scale) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 13 * scale, weight: .regular))
                        .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                    Text(keyword)
                        .font(FeatureFontFamily.Pretendard.regular.swiftUIFont(size: 14 * scale))
                        .foregroundColor(FeatureAsset.Color.textPrimary.swiftUIColor)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(keyword) 다시 검색")
            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .font(.system(size: 11 * scale, weight: .medium))
                    .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                    .frame(width: 32 * scale, height: 32 * scale)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(keyword) 검색어 삭제")
        }
        .frame(height: 44 * scale)
        .overlay(alignment: .bottom) { FeatureAsset.Color.borderLight.swiftUIColor.frame(height: 0.5 * scale) }
    }
}

private struct SearchBookRow: View {
    let book: BookSummary; let scale: CGFloat; let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16 * scale) {
                BookCoverView(urlString: book.coverImageUrl, width: 54 * scale, height: 68 * scale)
                VStack(alignment: .leading, spacing: 7 * scale) { Text(book.title).font(FeatureFontFamily.Pretendard.extraBold.swiftUIFont(size: 15 * scale)); Text("\(book.author) · \(book.libraryNumber)").font(FeatureFontFamily.Pretendard.regular.swiftUIFont(size: 12 * scale)).foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor) }
                Spacer(); BookStatusBadge(title: "재고 \(book.availableQuantity)권", scale: scale).opacity(book.loanAvailable ? 1 : 0.45)
            }.padding(.horizontal, 16 * scale).frame(width: 344 * scale, height: 88 * scale).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 16 * scale)).shadow(color: .black.opacity(0.15), radius: 10 * scale, x: scale, y: scale)
        }.buttonStyle(.plain).foregroundColor(.black)
    }
}

struct SearchView_Previews: PreviewProvider { static var previews: some View { SearchView().previewDevice("iPhone 16") } }
