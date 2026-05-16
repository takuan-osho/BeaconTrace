import Foundation

public struct InformationElementParser: Sendable {
    public init() {}

    public func parse(_ data: Data?) -> SecurityInfo {
        guard let data, !data.isEmpty else {
            return SecurityInfo(
                displayName: "Open",
                hasWPAInformationElement: false,
                hasRSNInformationElement: false
            )
        }

        var offset = data.startIndex
        var hasWPA = false
        var hasRSN = false
        var malformed = false
        var akmSuites: [AKMSuite] = []
        var pairwiseCiphers: [CipherSuite] = []

        while offset < data.endIndex {
            guard offset + 2 <= data.endIndex else {
                malformed = true
                break
            }

            let elementID = data[offset]
            let length = Int(data[offset + 1])
            let bodyStart = offset + 2
            let bodyEnd = bodyStart + length

            guard bodyEnd <= data.endIndex else {
                malformed = true
                break
            }

            let body = data[bodyStart..<bodyEnd]

            if elementID == 48 {
                hasRSN = true
                let parsed = parseRSN(body)
                malformed = malformed || parsed.malformed
                akmSuites.append(contentsOf: parsed.akmSuites)
                pairwiseCiphers.append(contentsOf: parsed.pairwiseCiphers)
            } else if elementID == 221, isWPAInformationElement(body) {
                hasWPA = true
            }

            offset = bodyEnd
        }

        return SecurityInfo(
            displayName: displayName(hasWPA: hasWPA, hasRSN: hasRSN, malformed: malformed, akmSuites: akmSuites),
            hasWPAInformationElement: hasWPA,
            hasRSNInformationElement: hasRSN,
            akmSuites: unique(akmSuites),
            pairwiseCiphers: unique(pairwiseCiphers)
        )
    }

    private func parseRSN(_ body: Data.SubSequence) -> (akmSuites: [AKMSuite], pairwiseCiphers: [CipherSuite], malformed: Bool) {
        let bytes = Array(body)
        guard bytes.count >= 8 else {
            return ([], [], true)
        }

        var index = 2
        var pairwiseCiphers: [CipherSuite] = []
        var akmSuites: [AKMSuite] = []

        index += 4

        guard index + 2 <= bytes.count else {
            return (akmSuites, pairwiseCiphers, true)
        }

        let pairwiseCount = Int(bytes[index]) | (Int(bytes[index + 1]) << 8)
        index += 2

        guard index + pairwiseCount * 4 <= bytes.count else {
            return (akmSuites, pairwiseCiphers, true)
        }

        for _ in 0..<pairwiseCount {
            pairwiseCiphers.append(cipherSuite(bytes[index..<index + 4]))
            index += 4
        }

        guard index + 2 <= bytes.count else {
            return (akmSuites, pairwiseCiphers, true)
        }

        let akmCount = Int(bytes[index]) | (Int(bytes[index + 1]) << 8)
        index += 2

        guard index + akmCount * 4 <= bytes.count else {
            return (akmSuites, pairwiseCiphers, true)
        }

        for _ in 0..<akmCount {
            akmSuites.append(akmSuite(bytes[index..<index + 4]))
            index += 4
        }

        return (akmSuites, pairwiseCiphers, false)
    }

    private func isWPAInformationElement(_ body: Data.SubSequence) -> Bool {
        let bytes = Array(body)
        return bytes.count >= 4
            && bytes[0] == 0x00
            && bytes[1] == 0x50
            && bytes[2] == 0xf2
            && bytes[3] == 0x01
    }

    private func akmSuite(_ bytes: ArraySlice<UInt8>) -> AKMSuite {
        guard bytes.count == 4 else {
            return .unknown
        }

        switch bytes.last {
        case 1, 3, 5:
            return .enterprise
        case 2:
            return .psk
        case 8:
            return .sae
        case 18:
            return .owe
        default:
            return .unknown
        }
    }

    private func cipherSuite(_ bytes: ArraySlice<UInt8>) -> CipherSuite {
        guard bytes.count == 4 else {
            return .unknown
        }

        switch bytes.last {
        case 2:
            return .tkip
        case 4:
            return .ccmp
        default:
            return .unknown
        }
    }

    private func displayName(hasWPA: Bool, hasRSN: Bool, malformed: Bool, akmSuites: [AKMSuite]) -> String {
        if malformed {
            return "Unknown"
        }

        if hasWPA && hasRSN {
            return "WPA/WPA2-Personal"
        }

        if hasWPA {
            return "WPA-Personal"
        }

        guard hasRSN else {
            return "Open"
        }

        let suiteSet = Set(akmSuites)
        if suiteSet.contains(.sae), suiteSet.contains(.psk) {
            return "WPA2/WPA3-Personal"
        }

        if suiteSet.contains(.sae) {
            return "WPA3-Personal"
        }

        if suiteSet.contains(.psk) {
            return "WPA2-Personal"
        }

        if suiteSet.contains(.enterprise) {
            return "WPA2-Enterprise"
        }

        if suiteSet.contains(.owe) {
            return "OWE"
        }

        return "Unknown"
    }

    private func unique<T: Hashable>(_ values: [T]) -> [T] {
        var seen: Set<T> = []
        return values.filter { seen.insert($0).inserted }
    }
}
