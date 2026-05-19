@testable import BeaconTraceCore
import Foundation
import Testing

@Suite("Network ordering")
struct NetworkOrderingTests {
    @Test("Identifier comparison falls back to exact string order")
    func identifierComparisonFallsBackToExactStringOrder() {
        #expect(NetworkOrdering.compareIdentifier("a", "b", localizedOrder: .orderedSame) == .orderedAscending)
        #expect(NetworkOrdering.compareIdentifier("b", "a", localizedOrder: .orderedSame) == .orderedDescending)
    }
}
