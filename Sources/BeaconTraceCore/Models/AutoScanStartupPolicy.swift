import Foundation

public enum AutoScanStartupAction: Equatable, Sendable {
    case leaveIdle
    case startAutoScan
    case requirePermission
}

public enum AutoScanStartupPolicy: Sendable {
    public static func action(
        defaultAutoScanEnabled: Bool,
        locationState: LocationAuthorizationState
    ) -> AutoScanStartupAction {
        guard defaultAutoScanEnabled else {
            return .leaveIdle
        }

        return locationState == .authorized ? .startAutoScan : .requirePermission
    }
}
