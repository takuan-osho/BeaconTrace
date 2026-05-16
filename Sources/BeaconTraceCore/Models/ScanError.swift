import Foundation

public enum ScanError: Error, Equatable, Sendable, CustomStringConvertible {
    case permissionRequired
    case interfaceUnavailable
    case scanFailed(String)
    case unsupportedEnvironment(String)

    public var description: String {
        switch self {
        case .permissionRequired:
            "Location permission is required before Wi-Fi scanning."
        case .interfaceUnavailable:
            "Wi-Fi interface is unavailable."
        case .scanFailed(let message):
            "Scan failed: \(message)"
        case .unsupportedEnvironment(let message):
            message
        }
    }
}
