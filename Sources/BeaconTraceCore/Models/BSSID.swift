import Foundation

public struct BSSID: Hashable, Sendable, CustomStringConvertible {
    public let value: String

    public init?(_ rawValue: String?) {
        guard let rawValue else {
            return nil
        }

        let normalized = rawValue
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        let parts = normalized.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 6,
              parts.allSatisfy({ part in
                  part.count == 2 && part.allSatisfy(\.isHexDigit)
              })
        else {
            return nil
        }

        self.value = normalized
    }

    public var description: String {
        value
    }
}
