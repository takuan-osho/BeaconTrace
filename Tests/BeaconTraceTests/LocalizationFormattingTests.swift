@testable import BeaconTrace
import Testing

@Suite("Localization formatting")
struct LocalizationFormattingTests {
    @Test("Formats interval values without leaking placeholders")
    func formatsIntervalValuesWithoutLeakingPlaceholders() {
        assertFormatted(L10n.toolbarInterval(seconds: "5"), contains: ["5"])
        assertFormatted(L10n.settingsInterval(seconds: "5"), contains: ["5"])
    }

    @Test("Formats signal values without leaking placeholders")
    func formatsSignalValuesWithoutLeakingPlaceholders() {
        assertFormatted(L10n.string(.notConnected), contains: [])
        assertFormatted(L10n.percentValue(94), contains: ["94"])
        assertFormatted(L10n.dbmValue(-43), contains: ["-43"])
        assertFormatted(
            L10n.signalAccessibilityValue(rssi: -43, percentage: 94),
            contains: ["-43", "94"]
        )
    }

    @Test("Formats channel occupancy values without leaking placeholders")
    func formatsChannelOccupancyValuesWithoutLeakingPlaceholders() {
        assertFormatted(
            L10n.channelOccupancyAccessibilityValue(channel: 6, widthMHz: 40, rssi: -61),
            contains: ["6", "40", "-61"]
        )
        assertFormatted(
            L10n.channelOccupancyAccessibilityRow(
                displayName: "BeaconTrace-Lab",
                channel: 6,
                widthMHz: 40,
                rssi: -61
            ),
            contains: ["BeaconTrace-Lab", "6", "40", "-61"]
        )
    }

    private func assertFormatted(_ value: String, contains fragments: [String]) {
        #expect(!value.contains("%@"))
        #expect(!value.contains("%1$@"))
        #expect(!value.contains("%2$@"))
        #expect(!value.contains("%3$@"))
        #expect(!value.contains("%4$@"))

        for fragment in fragments {
            #expect(value.contains(fragment))
        }
    }
}
