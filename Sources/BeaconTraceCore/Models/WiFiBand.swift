import Foundation

public enum WiFiBand: String, CaseIterable, Sendable {
    case twoPointFourGHz = "2.4 GHz"
    case fiveGHz = "5 GHz"
    case sixGHz = "6 GHz"
    case unknown = "Unknown"
}
