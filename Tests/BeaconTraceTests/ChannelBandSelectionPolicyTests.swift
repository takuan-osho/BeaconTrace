import BeaconTraceCore
import Testing

@Suite("Channel band selection policy")
struct ChannelBandSelectionPolicyTests {
    @Test("Sync on follows a specific sidebar band")
    func syncOnFollowsSpecificSidebarBand() {
        let displayedBand = ChannelBandSelectionPolicy.displayedBand(
            manualSelection: .twoPointFourGHz,
            sidebarSelection: .fiveGHz,
            syncsWithSidebar: true
        )

        #expect(displayedBand == .fiveGHz)
        #expect(ChannelBandSelectionPolicy.allowsManualSelection(
            sidebarSelection: .fiveGHz,
            syncsWithSidebar: true
        ) == false)
    }

    @Test("Sync on preserves manual selection when sidebar is All")
    func syncOnPreservesManualSelectionWhenSidebarIsAll() {
        let displayedBand = ChannelBandSelectionPolicy.displayedBand(
            manualSelection: .sixGHz,
            sidebarSelection: nil,
            syncsWithSidebar: true
        )

        #expect(displayedBand == .sixGHz)
        #expect(ChannelBandSelectionPolicy.allowsManualSelection(
            sidebarSelection: nil,
            syncsWithSidebar: true
        ) == true)
    }

    @Test("Sync off ignores the sidebar band")
    func syncOffIgnoresSidebarBand() {
        let displayedBand = ChannelBandSelectionPolicy.displayedBand(
            manualSelection: .twoPointFourGHz,
            sidebarSelection: .fiveGHz,
            syncsWithSidebar: false
        )

        #expect(displayedBand == .twoPointFourGHz)
        #expect(ChannelBandSelectionPolicy.allowsManualSelection(
            sidebarSelection: .fiveGHz,
            syncsWithSidebar: false
        ) == true)
    }

    @Test("Sync on treats unknown sidebar band as manual selection")
    func syncOnTreatsUnknownSidebarBandAsManualSelection() {
        let displayedBand = ChannelBandSelectionPolicy.displayedBand(
            manualSelection: .sixGHz,
            sidebarSelection: .unknown,
            syncsWithSidebar: true
        )

        #expect(displayedBand == .sixGHz)
        #expect(ChannelBandSelectionPolicy.allowsManualSelection(
            sidebarSelection: .unknown,
            syncsWithSidebar: true
        ) == true)
    }
}
