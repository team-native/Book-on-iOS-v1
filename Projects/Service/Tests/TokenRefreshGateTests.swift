import XCTest
@testable import Service

final class TokenRefreshGateTests: XCTestCase {
    func testConcurrentRefreshRequestsShareOneOperation() async throws {
        let gate = TokenRefreshGate()
        let counter = RefreshOperationCounter()

        async let first = gate.refresh {
            await counter.run()
        }
        async let second = gate.refresh {
            await counter.run()
        }

        let results = try await [first, second]
        XCTAssertEqual(results, [true, true])
        let operationCount = await counter.count
        XCTAssertEqual(operationCount, 1)
    }
}

private actor RefreshOperationCounter {
    private(set) var count = 0

    func run() async -> Bool {
        count += 1
        try? await Task.sleep(for: .milliseconds(50))
        return true
    }
}
