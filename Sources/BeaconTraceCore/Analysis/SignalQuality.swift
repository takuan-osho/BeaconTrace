import Foundation

public enum SignalQualityCategory: String, Equatable, Sendable {
    case excellent = "Excellent"
    case good = "Good"
    case fair = "Fair"
    case poor = "Poor"
}

public struct SignalQuality: Equatable, Sendable {
    public let percentage: Int
    public let category: SignalQualityCategory

    public init(rssi: Int) {
        let clamped = min(max(rssi, -90), -40)
        percentage = Int(((Double(clamped + 90) / 50.0) * 100.0).rounded())

        switch rssi {
        case (-50)...:
            category = .excellent
        case -60 ... -51:
            category = .good
        case -70 ... -61:
            category = .fair
        default:
            category = .poor
        }
    }
}
