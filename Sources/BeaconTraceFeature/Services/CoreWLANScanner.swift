import BeaconTraceCore
import CoreWLAN
import Foundation
import OSLog

struct CoreWLANScanner: WiFiScanning {
    private let parser = InformationElementParser()
    private let channelCalculator = ChannelBlockCalculator()
    private let logger = Logger(subsystem: "com.takuan-osho.BeaconTrace", category: "scan")

    func scan() async throws -> ScanSnapshot {
        try await Task.detached(priority: .userInitiated) {
            let start = ContinuousClock.now

            guard let interface = CWWiFiClient.shared().interface() else {
                throw ScanError.interfaceUnavailable
            }

            do {
                self.logger.info("Wi-Fi scan started")
                let connectedBSSID = BSSID(interface.bssid())
                let scannedNetworks = try interface.scanForNetworks(withName: nil)
                let convertedNetworks = scannedNetworks.map { network in
                    self.convert(network, connectedBSSID: connectedBSSID)
                }
                let networks = Self.deduplicatedAndDisplaySortedNetworks(from: convertedNetworks)

                self.logger.info("Wi-Fi scan finished with \(networks.count, privacy: .public) results")
                return ScanSnapshot(
                    networks: networks,
                    scannedAt: Date(),
                    duration: start.duration(to: ContinuousClock.now)
                )
            } catch let scanError as ScanError {
                throw scanError
            } catch {
                let errorDescription = String(describing: error)
                self.logger.error("Wi-Fi scan failed: \(errorDescription, privacy: .private)")
                throw ScanError.scanFailed(errorDescription)
            }
        }
        .value
    }

    private func convert(_ network: CWNetwork, connectedBSSID: BSSID?) -> WiFiNetwork {
        let ssid = network.ssid?.isEmpty == false ? network.ssid : nil
        let bssid = BSSID(network.bssid)
        let channel = channelInfo(from: network.wlanChannel)
        let coreWLANClassifications = coreWLANClassifications(from: network)
        var security = parser.parse(
            network.informationElementData,
            coreWLANClassifications: coreWLANClassifications
        )
        security.coreWLANDiagnostics = CoreWLANSecurityDiagnostics(
            supportsWEP: network.supportsSecurity(.WEP),
            supportsWPA: network.supportsSecurity(.wpaPersonal),
            supportsWPA2: network.supportsSecurity(.wpa2Personal),
            supportsWPA3: network.supportsSecurity(.wpa3Personal)
        )

        return WiFiNetwork(
            id: NetworkObservationID(ssid: ssid, bssid: bssid),
            ssid: ssid,
            bssid: bssid,
            rssi: network.rssiValue,
            channel: channel,
            security: security,
            isConnected: bssid != nil && bssid == connectedBSSID,
            observedAt: Date()
        )
    }

    static func deduplicatedNetworks(from networks: [WiFiNetwork]) -> [WiFiNetwork] {
        Array(
            networks.reduce(into: [NetworkObservationID: WiFiNetwork]()) { deduplicated, network in
                guard let current = deduplicated[network.id] else {
                    deduplicated[network.id] = network
                    return
                }

                if isPreferred(network, over: current) {
                    deduplicated[network.id] = network
                }
            }
            .values
        )
    }

    static func deduplicatedAndDisplaySortedNetworks(from networks: [WiFiNetwork]) -> [WiFiNetwork] {
        deduplicatedNetworks(from: networks)
            .sorted(by: NetworkOrdering.displayPrecedes)
    }

    private static func isPreferred(_ candidate: WiFiNetwork, over current: WiFiNetwork) -> Bool {
        if candidate.isConnected != current.isConnected {
            return candidate.isConnected
        }

        if (candidate.ssid != nil) != (current.ssid != nil) {
            return candidate.ssid != nil
        }

        if candidate.rssi != current.rssi {
            return candidate.rssi > current.rssi
        }

        return NetworkOrdering.duplicateTieBreakPrecedes(candidate, current)
    }

    private func channelInfo(from channel: CWChannel?) -> ChannelInfo {
        guard let channel else {
            return ChannelInfo(primary: 0, band: .unknown)
        }

        return channelCalculator.channelInfo(
            primary: channel.channelNumber,
            band: band(from: channel.channelBand),
            widthMHz: width(from: channel.channelWidth)
        )
    }

    private func band(from band: CWChannelBand) -> WiFiBand {
        switch band {
        case .band2GHz:
            .twoPointFourGHz
        case .band5GHz:
            .fiveGHz
        case .band6GHz:
            .sixGHz
        default:
            .unknown
        }
    }

    private func width(from width: CWChannelWidth) -> Int? {
        switch width {
        case .width20MHz:
            20
        case .width40MHz:
            40
        case .width80MHz:
            80
        case .width160MHz:
            160
        default:
            nil
        }
    }

    private func coreWLANClassifications(from network: CWNetwork) -> Set<CoreWlanSecurityClassification> {
        Self.coreWLANClassifications { security in
            network.supportsSecurity(security)
        }
    }

    static func coreWLANClassifications(
        supportsSecurity: (CWSecurity) -> Bool
    ) -> Set<CoreWlanSecurityClassification> {
        var classifications: Set<CoreWlanSecurityClassification> = []

        if supportsSecurity(.none) {
            classifications.insert(.open)
        }
        if supportsSecurity(.WEP) {
            classifications.insert(.wep)
        }
        if supportsSecurity(.wpaPersonal) {
            classifications.insert(.wpaPersonal)
        }
        if supportsSecurity(.wpaPersonalMixed) {
            classifications.insert(.wpaPersonalMixed)
        }
        if supportsSecurity(.wpa2Personal) {
            classifications.insert(.wpa2Personal)
        }
        if supportsSecurity(.wpaEnterprise) {
            classifications.insert(.wpaEnterprise)
        }
        if supportsSecurity(.wpaEnterpriseMixed) {
            classifications.insert(.wpaEnterpriseMixed)
        }
        if supportsSecurity(.wpa2Enterprise) {
            classifications.insert(.wpa2Enterprise)
        }
        if supportsSecurity(.wpa3Personal) {
            classifications.insert(.wpa3Personal)
        }
        if supportsSecurity(.wpa3Enterprise) {
            classifications.insert(.wpa3Enterprise)
        }
        if supportsSecurity(.wpa3Transition) {
            classifications.insert(.wpa3Transition)
        }
        if supportsSecurity(.OWE) {
            classifications.insert(.owe)
        }
        if supportsSecurity(.oweTransition) {
            classifications.insert(.oweTransition)
        }

        return classifications.isEmpty ? [.unknown] : classifications
    }
}
