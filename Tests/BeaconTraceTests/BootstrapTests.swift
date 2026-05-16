import Testing

@Suite("BeaconTrace bootstrap")
struct BootstrapTests {
    @Test("Package test target is configured")
    func packageTestTargetIsConfigured() {
        let packageHasBootstrapTest = true
        #expect(packageHasBootstrapTest)
    }
}
