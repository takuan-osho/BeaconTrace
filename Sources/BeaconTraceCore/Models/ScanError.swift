import Foundation

public enum ScanError: Error, Equatable, Sendable, CustomStringConvertible {
    case permissionRequired
    case interfaceUnavailable
    case scanFailed

    public var description: String {
        switch self {
        case .permissionRequired:
            "Location permission is required before Wi-Fi scanning."
        case .interfaceUnavailable:
            "Wi-Fi interface is unavailable."
        case .scanFailed:
            "Scan failed. Check Wi-Fi and Location settings, then try again."
        }
    }
}
