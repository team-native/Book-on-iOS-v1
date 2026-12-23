import SwiftUI
import Service

public struct SearchView: View {
    @State private var query: String
    @State private var didSearch: Bool
    @State private var showsEmptyQueryAlert = false
    @StateObject private var viewModel: SearchBooksViewModel
    private let onShowBookDetail: (Int, String?) -> Void
    private let showsDismissButton: Bool
    private let onDismiss: () -> Void

    public init(
        initialQuery: String = "",
        booksService: BooksService = BooksService(),
        onShowBookDetail: @escaping (Int, String?) -> Void = { _, _ in },
        showsDismissButton: Bool = false,
        onDismiss: @escaping () -> Void = {}
    ) {
        let value = initialQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        _query = State(initialValue: value); _didSearch = State(initialValue: !value.isEmpty)
        _viewModel = StateObject(wrappedValue: SearchBooksViewModel(service: booksService))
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
            if didSearch { await viewModel.search(query) } else { await viewModel.loadPopularKeywords() }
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
                        SearchBookRow(book: book, scale: scale) {
                            onShowBookDetail(book.bookId, viewModel.searchSessionId)
                        }
                            .onAppear { Task { await viewModel.loadMoreIfNeeded(currentBook: book) } }
                    }
                }.padding(.bottom, 40 * scale)
            }.frame(width: 344 * scale, height: availableHeight)
        } else if !didSearch {
            popularKeywordContent(scale: scale, availableHeight: availableHeight)
        } else { emptyState(scale: scale) }
    }

    @ViewBuilder
    private func popularKeywordContent(scale: CGFloat, availableHeight: CGFloat) -> some View {
        if viewModel.isLoadingPopularKeywords {
            ProgressView()
                .frame(width: 344 * scale)
                .padding(.top, 150 * scale)
        } else if let message = viewModel.popularKeywordsErrorMessage {
            VStack(spacing: 12 * scale) {
                Text(message)
                    .multilineTextAlignment(.center)
                Button("다시 시도") {
                    Task { await viewModel.loadPopularKeywords() }
                }
            }
            .font(FeatureFontFamily.Pretendard.medium.swiftUIFont(size: 12 * scale))
            .frame(width: 344 * scale)
            .padding(.top, 120 * scale)
        } else if !viewModel.popularKeywords.isEmpty {
            VStack(alignment: .leading, spacing: 14 * scale) {
                Text("인기 검색어").font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 15 * scale))
                ForEach(viewModel.popularKeywords) { item in
                    Button("# \(item.keyword)  ·  \(item.searchCount)") {
                        query = item.keyword
                        didSearch = true
                        Task { await viewModel.search(item.keyword, source: "POPULAR") }
                    }
                    .font(FeatureFontFamily.Pretendard.medium.swiftUIFont(size: 13 * scale))
                    .foregroundColor(.black)
                }
                Spacer()
            }
            .padding(.top, 12 * scale)
            .frame(width: 344 * scale, height: availableHeight, alignment: .topLeading)
        } else {
            Text("아직 인기 검색어가 없어요.\n원하는 책을 검색해보세요.")
                .font(FeatureFontFamily.Pretendard.medium.swiftUIFont(size: 12 * scale))
                .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                .multilineTextAlignment(.center)
                .frame(width: 344 * scale)
                .padding(.top, 150 * scale)
        }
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
        Task { await viewModel.search(keyword) }
    }

    private func emptyState(scale: CGFloat) -> some View {
        VStack(spacing: 16 * scale) { Image(systemName: "book.closed").font(.system(size: 62 * scale, weight: .thin)); Text(didSearch ? "검색된 책이 없어요\n다른 검색어를 입력해보세요" : "책 제목을 검색해보세요").multilineTextAlignment(.center) }
            .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor).frame(width: 344 * scale).padding(.top, 150 * scale)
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
