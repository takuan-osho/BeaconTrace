import BeaconTraceCore
import CoreLocation
import Foundation

@MainActor
protocol LocationPermissionProviding: AnyObject {
    var authorizationState: LocationAuthorizationState { get }
    var onAuthorizationChange: (@MainActor (LocationAuthorizationState) -> Void)? { get set }

    func requestAuthorization()
}

@MainActor
final class LocationPermissionService: NSObject, LocationPermissionProviding, @preconcurrency CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    var onAuthorizationChange: (@MainActor (LocationAuthorizationState) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
    }

    var authorizationState: LocationAuthorizationState {
        Self.map(manager.authorizationStatus)
    }

    func requestAuthorization() {
        manager.requestWhenInUseAuthorization()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        onAuthorizationChange?(Self.map(manager.authorizationStatus))
    }

    private static func map(_ status: CLAuthorizationStatus) -> LocationAuthorizationState {
        switch status {
        case .notDetermined:
            .notDetermined
        case .authorizedAlways, .authorizedWhenInUse:
            .authorized
        case .denied:
            .denied
        case .restricted:
            .restricted
        @unknown default:
            .unknown
        }
    }
}
