import BeaconTraceCore
import Testing

@Suite("Auto scan startup policy")
struct AutoScanStartupPolicyTests {
    @Test("Leaves auto scan idle when the default is off")
    func leavesIdleWhenDefaultIsOff() {
        #expect(AutoScanStartupPolicy.action(
            defaultAutoScanEnabled: false,
            locationState: .authorized
        ) == .leaveIdle)
    }

    @Test("Starts auto scan only when location is authorized")
    func startsOnlyWhenAuthorized() {
        #expect(AutoScanStartupPolicy.action(
            defaultAutoScanEnabled: true,
            locationState: .authorized
        ) == .startAutoScan)
    }

    @Test("Requires permission without requesting it at startup")
    func requiresPermissionWithoutRequestingAtStartup() {
        for state in [
            LocationAuthorizationState.notDetermined,
            .denied,
            .restricted,
            .unknown
        ] {
            #expect(AutoScanStartupPolicy.action(
                defaultAutoScanEnabled: true,
                locationState: state
            ) == .requirePermission)
        }
    }
}
