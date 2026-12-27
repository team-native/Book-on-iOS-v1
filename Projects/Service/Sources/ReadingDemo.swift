#if DEBUG
import Foundation

public enum ReadingDemo {
    #if READING_DEMO
    public static let enabled = true
    #else
    public static let enabled = ProcessInfo.processInfo.arguments.contains("-ReadingDemo")
    #endif

    public static let marathon = MarathonData(
        read365Id: "demo", memberKey: "demo", schoolKey: "demo", activeCount: 1,
        marathons: [
            MarathonSummary(
                readingMarathonKey: "demo", contestName: "독서마라톤", myTotalPage: 640,
                deadLineDays: nil, course: MarathonCourse(courseName: "독서 코스", completeDistance: "1000")
            )
        ]
    )

    public static var currentLoan: CurrentLoan {
        CurrentLoan(
            loanId: -1, bookId: -1, title: "시간을 파는 상점", author: "김선영",
            borrowedAt: date(-13), dueDate: date(1), dDay: 1, extensionAvailable: false, status: "BORROWED"
        )
    }

    public static var history: [LoanHistoryItem] {
        let loan = currentLoan
        return [
            LoanHistoryItem(
                loanId: loan.loanId, bookId: loan.bookId, title: loan.title, borrowedAt: loan.borrowedAt,
                dueDate: loan.dueDate, returnedAt: nil, status: loan.status
            ),
            LoanHistoryItem(
                loanId: -2, bookId: -2, title: "어린 왕자", borrowedAt: date(-24),
                dueDate: date(-10), returnedAt: date(-14), status: "RETURNED"
            ),
            LoanHistoryItem(
                loanId: -3, bookId: -3, title: "데미안", borrowedAt: date(-38),
                dueDate: date(-24), returnedAt: date(-27), status: "RETURNED"
            )
        ]
    }

    private static func date(_ offset: Int) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date())
    }

    public static var ranking: ReaderRankingData {
        let readers = [
            ("김하늘", 32), ("윤지호", 25), ("이서윤", 19), ("한도윤", 15), ("박지우", 12),
            ("정수아", 9), ("최민준", 6), ("김다은", 4), ("나", history.count), ("강서진", 2)
        ]
        let departments = ["소프트웨어개발과", "스마트IoT과", "인공지능과"]
        let items = readers.enumerated().map { index, reader in
            ReaderRanking(
                rank: index + 1, userId: -(index + 1), name: reader.0,
                department: departments[index % departments.count], profileImageUrl: nil, loanCount: reader.1
            )
        }
        let year = Calendar.current.component(.year, from: Date())
        return ReaderRankingData(year: year, resetPolicy: "YEARLY", items: items)
    }
}
#endif
