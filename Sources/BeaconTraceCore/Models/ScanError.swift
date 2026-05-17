import Foundation

public enum ScanError: Error, Equatable, Sendable, CustomStringConvertible {
    case permissionRequired
    case interfaceUnavailable
    case unsupportedEnvironment(String)
    case scanFailed(String)

    public var description: String {
        switch self {
        case .permissionRequired:
            "Location permission is required before Wi-Fi scanning."
        case .interfaceUnavailable:
            "Wi-Fi interface is unavailable."
        case .unsupportedEnvironment(let message), .scanFailed(let message):
            message
        }
    }
}
