import SwiftUI
import Service

@MainActor
private final class LoanHistoryViewModel: ObservableObject {
    @Published var currentLoans: [CurrentLoan] = []
    @Published var history: [LoanHistoryItem] = []
    @Published var isLoading = false
    @Published var extendingLoanId: Int?
    @Published var errorMessage: String?
    /// 연장 성공 안내 문구. 값이 있으면 완료 알림을 띄웁니다.
    @Published var extensionNotice: String?
    /// 연장 실패 문구. 목록은 그대로 두고 알림으로만 보여 줍니다.
    @Published var extendErrorMessage: String?
    private let service: LoanService
    private var loadRequestID = UUID()

    init(service: LoanService) { self.service = service }

    func load(status: String) async {
        #if DEBUG
        if ReadingDemo.enabled {
            currentLoans = [ReadingDemo.currentLoan]
            history = ReadingDemo.history.filter { status == "ALL" || $0.status == status }
            return
        }
        #endif
        let requestID = UUID()
        loadRequestID = requestID
        isLoading = true; errorMessage = nil
        defer {
            if loadRequestID == requestID { isLoading = false }
        }
        do {
            if status == "BORROWED" {
                let result = try await service.fetchCurrentLoans()
                if loadRequestID == requestID { currentLoans = result }
            } else {
                let result = try await service.fetchHistory(status: status).items
                if loadRequestID == requestID { history = result }
            }
        } catch {
            if loadRequestID == requestID { errorMessage = UserFacingError.message(for: error) }
        }
    }

    func extend(_ loan: CurrentLoan) async {
        guard extendingLoanId == nil, loan.extensionAvailable else { return }
        extendingLoanId = loan.loanId
        defer { extendingLoanId = nil }

        let result: LoanExtensionResult
        do {
            result = try await service.extendLoan(loanId: loan.loanId)
        } catch {
            extendErrorMessage = UserFacingError.message(for: error)
            return
        }

        var notice = "반납일이 \(result.newDueDate)로 연장됐어요."
        if !result.extensionAvailable { notice += "\n이 도서는 더 이상 연장할 수 없어요." }
        do {
            currentLoans = try await service.fetchCurrentLoans()
        } catch {
            // 연장 자체는 성공했으므로 실패로 알리지 않고, 목록이 이전 상태일 수 있음을 덧붙입니다.
            notice += "\n목록을 새로고침하지 못했어요. 화면을 다시 열어 확인해주세요."
        }
        extensionNotice = notice
    }
}

public struct LoanHistoryView: View {
    private enum Filter: String { case borrowing = "BORROWED", returned = "RETURNED", all = "ALL" }
    @State private var filter: Filter = .borrowing
    @State private var pendingExtensionLoan: CurrentLoan?
    @StateObject private var viewModel: LoanHistoryViewModel
    private let onBack: () -> Void

    public init(loanService: LoanService = LoanService(), onBack: @escaping () -> Void = {}) {
        _viewModel = StateObject(wrappedValue: LoanHistoryViewModel(service: loanService))
        self.onBack = onBack
    }

    public var body: some View {
        GeometryReader { geo in
            let scale = geo.size.width / 392
            ZStack(alignment: .topLeading) {
                Color.white.ignoresSafeArea()
                AppBackButton(scale: scale, action: onBack).offset(x: 25 * scale, y: 6 * scale)
                Text("대출 / 반납 내역").font(FeatureFontFamily.Pretendard.bold.swiftUIFont(size: 16 * scale)).offset(x: 146 * scale, y: 16 * scale)
                HStack(spacing: 10 * scale) {
                    filterChip("대출 중 \(viewModel.currentLoans.count)", .borrowing, scale)
                    filterChip("반납 완료", .returned, scale)
                    filterChip("전체", .all, scale)
                }.offset(x: 23 * scale, y: 60 * scale)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 16 * scale) {
                        if viewModel.isLoading { ProgressView().frame(maxWidth: .infinity).padding(.top, 40) }
                        else if let error = viewModel.errorMessage { Text(error).foregroundColor(.red).font(.caption) }
                        else if filter == .borrowing { currentContent(scale: scale) }
                        else { historyContent(scale: scale) }
                    }.padding(.bottom, 30)
                }.frame(width: 344 * scale, height: max(0, geo.size.height - 132 * scale)).offset(x: 24 * scale, y: 116 * scale)
            }
        }
        .background(Color.white.ignoresSafeArea())
        .task { await viewModel.load(status: filter.rawValue) }
        .alert(
            "대출을 연장할까요?",
            isPresented: Binding(
                get: { pendingExtensionLoan != nil },
                set: { if !$0 { pendingExtensionLoan = nil } }
            ),
            presenting: pendingExtensionLoan
        ) { loan in
            Button("취소", role: .cancel) {}
            Button("연장") { Task { await viewModel.extend(loan) } }
        } message: { loan in
            Text("『\(loan.title)』의 반납일을 연장합니다.")
        }
        .alert("연장 완료", isPresented: isPresenting(\.extensionNotice)) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(viewModel.extensionNotice ?? "")
        }
        .alert("연장하지 못했어요", isPresented: isPresenting(\.extendErrorMessage)) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(viewModel.extendErrorMessage ?? "")
        }
    }

    private func isPresenting(_ keyPath: ReferenceWritableKeyPath<LoanHistoryViewModel, String?>) -> Binding<Bool> {
        Binding(
            get: { viewModel[keyPath: keyPath] != nil },
            set: { if !$0 { viewModel[keyPath: keyPath] = nil } }
        )
    }

    private func filterChip(_ title: String, _ value: Filter, _ scale: CGFloat) -> some View {
        FilterChip(title: title, isSelected: filter == value, scale: scale) {
            filter = value
            Task { await viewModel.load(status: value.rawValue) }
        }
    }

    @ViewBuilder private func currentContent(scale: CGFloat) -> some View {
        if viewModel.currentLoans.isEmpty { Text("현재 대출 중인 도서가 없어요.").foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor) }
        ForEach(viewModel.currentLoans) { loan in
            LoanHistoryRow(
                title: loan.title,
                author: loan.author,
                dueText: "반납 \(loan.dueDate)",
                badge: loan.extensionAvailable
                    ? (viewModel.extendingLoanId == loan.loanId ? "연장 중" : "연장하기")
                    : dDayText(loan.dDay),
                scale: scale,
                action: loan.extensionAvailable ? { pendingExtensionLoan = loan } : nil
            )
        }
    }

    @ViewBuilder private func historyContent(scale: CGFloat) -> some View {
        if viewModel.history.isEmpty { Text("대출 이력이 없어요.").foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor) }
        ForEach(viewModel.history) { loan in
            LoanHistoryRow(
                title: loan.title,
                dueText: loan.returnedAt.map { "반납 \($0)" } ?? "반납 예정 \(loan.dueDate)",
                badge: statusTitle(loan.status),
                isCompleted: loan.status == "RETURNED",
                scale: scale,
                action: nil
            )
        }
    }

    private func statusTitle(_ status: String) -> String {
        switch status { case "RETURNED": return "반납 완료"; case "OVERDUE": return "연체"; default: return "대출 중" }
    }

    private func dDayText(_ dDay: Int) -> String {
        if dDay > 0 { return "D-\(dDay)" }
        if dDay == 0 { return "D-Day" }
        return "D+\(abs(dDay))"
    }
}

struct LoanHistoryView_Previews: PreviewProvider { static var previews: some View { LoanHistoryView().previewDevice("iPhone 16") } }
