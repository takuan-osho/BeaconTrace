import Foundation

public enum ChannelBandSelectionPolicy {
    public static func displayedBand(
        manualSelection: WiFiBand,
        sidebarSelection: WiFiBand?,
        syncsWithSidebar: Bool
    ) -> WiFiBand {
        guard syncsWithSidebar, let sidebarSelection, sidebarSelection != .unknown else {
            return manualSelection
        }

        return sidebarSelection
    }

    public static func allowsManualSelection(
        sidebarSelection: WiFiBand?,
        syncsWithSidebar: Bool
    ) -> Bool {
        guard syncsWithSidebar, let sidebarSelection, sidebarSelection != .unknown else {
            return true
        }

        return false
    }
}
