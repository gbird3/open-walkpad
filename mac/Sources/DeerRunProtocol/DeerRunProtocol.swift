import Foundation

/// DeerRun 0xFBA0 encoder and decoder. Packet bytes match `protocol.py` and `static/protocol.js`.
public enum DeerRunProtocol {
    public static let serviceUUID = "0000fba0-0000-1000-8000-00805f9b34fb"
    public static let writeCharacteristicUUID = "0000fba1-0000-1000-8000-00805f9b34fb"
    public static let notifyCharacteristicUUID = "0000fba2-0000-1000-8000-00805f9b34fb"

    public static let heartbeatPacket = Data([0x6A, 0x05, 0xFD, 0xF8, 0x43])

    public static let commandStop: UInt8 = 0
    public static let commandPause: UInt8 = 2
    public static let commandStartSetSpeed: UInt8 = 4

    public static let defaultUserID: UInt64 = 58_965_456_623
    public static let kmhPerMph = 1.609344

    public static let minSpeedKmh = 1.0
    public static let maxSpeedKmh = 6.0

    /// Build a 23-byte DeerRun 0xFBA0 command for 0xFBA1.
    /// `speedKmh` is encoded in thousandths of km/h (2.4 km/h -> 2400).
    public static func makeCommandPacket(
        command: UInt8,
        speedKmh: Double = 0.0,
        mphDisplay: Bool = true,
        weightKg: Int = 80,
        userID: UInt64 = defaultUserID
    ) -> Data {
        var speed = speedKmh
        if speed > 0 {
            speed = max(minSpeedKmh, min(maxSpeedKmh, speed))
        }
        let speedMkph = Int((speed * 1000).rounded())

        var packet = Data(count: 23)
        packet[0] = 0x6A
        packet[1] = 0x17
        packet[6] = UInt8((speedMkph >> 8) & 0xFF)
        packet[7] = UInt8(speedMkph & 0xFF)
        packet[8] = speedMkph != 0 ? 5 : 1
        packet[9] = 0
        packet[10] = UInt8(max(30, min(200, weightKg)))
        packet[11] = 0

        let cmdByte = (command & 0xF7) | (mphDisplay ? 0x08 : 0x00)
        packet[12] = cmdByte

        for i in 0..<8 {
            packet[13 + i] = UInt8((userID >> (56 - i * 8)) & 0xFF)
        }

        var checksum: UInt8 = 0
        for i in 1...20 {
            checksum ^= packet[i]
        }
        packet[21] = checksum
        packet[22] = 0x43
        return packet
    }

    /// Parse a 31+ byte telemetry notification from 0xFBA2 (`0x66` or `0x67` frames).
    public static func parseNotification(_ data: Data) -> TreadmillStatus? {
        let bytes = [UInt8](data)
        guard bytes.count >= 31 else { return nil }
        guard bytes[0] == 0x66 || bytes[0] == 0x67 else { return nil }
        guard bytes[bytes.count - 1] == 0x43 else { return nil }

        var checksum: UInt8 = 0
        for i in 1..<(bytes.count - 2) {
            checksum ^= bytes[i]
        }
        guard checksum == bytes[bytes.count - 2] else { return nil }

        let currentSpeedKmh = Double(readUInt16(bytes, 3)) / 1000.0
        let targetSpeedKmh = Double(readUInt16(bytes, 5)) / 1000.0
        let distanceKm = Double(readUInt32(bytes, 7)) / 1000.0
        let steps = Int(readUInt32(bytes, 14))
        let calories = Int(readUInt16(bytes, 18))
        let durationSec = Int(readUInt32(bytes, 20) / 1000)

        let flags = bytes[26]
        let unitMode: UnitMode = (flags & 0x80) != 0 ? .mph : .kmh
        let runningBits = flags & 0x18

        let beltState: BeltState
        if runningBits == 0x18 {
            beltState = .starting
        } else if runningBits == 0x08 {
            beltState = .running
        } else if runningBits == 0x10 {
            beltState = .paused
        } else {
            beltState = .stopped
        }

        var maxSpeedKmh = Self.maxSpeedKmh
        if bytes.count >= 29 {
            let rawMax = Int(readUInt16(bytes, 27))
            if rawMax >= 2000 && rawMax <= 20000 {
                maxSpeedKmh = Double(rawMax) / 1000.0
            }
        }

        var serial = ""
        if bytes[0] == 0x66 && bytes.count >= 48 {
            let slice = bytes[32..<48]
            serial = String(decoding: slice, as: UTF8.self)
                .replacingOccurrences(of: "\0", with: "")
                .trimmingCharacters(in: .whitespaces)
        }

        return TreadmillStatus(
            beltState: beltState,
            speedKmh: roundTo(currentSpeedKmh, places: 3),
            targetSpeedKmh: roundTo(targetSpeedKmh, places: 3),
            distanceKm: roundTo(distanceKm, places: 3),
            steps: steps,
            calories: calories,
            durationSec: durationSec,
            unitMode: unitMode,
            maxSpeedKmh: roundTo(maxSpeedKmh, places: 2),
            serial: serial,
            rawHex: bytes.map { String(format: "%02x", $0) }.joined(),
            timestamp: Date().timeIntervalSince1970
        )
    }

    private static func readUInt16(_ bytes: [UInt8], _ offset: Int) -> UInt16 {
        (UInt16(bytes[offset]) << 8) | UInt16(bytes[offset + 1])
    }

    private static func readUInt32(_ bytes: [UInt8], _ offset: Int) -> UInt32 {
        (UInt32(bytes[offset]) << 24)
            | (UInt32(bytes[offset + 1]) << 16)
            | (UInt32(bytes[offset + 2]) << 8)
            | UInt32(bytes[offset + 3])
    }

    private static func roundTo(_ value: Double, places: Int) -> Double {
        let factor = pow(10.0, Double(places))
        return (value * factor).rounded() / factor
    }
}

public enum BeltState: String, Equatable, Sendable {
    case stopped
    case starting
    case running
    case paused
}

public enum UnitMode: String, Equatable, Sendable {
    case mph
    case kmh
}

public struct TreadmillStatus: Equatable, Sendable {
    public var beltState: BeltState
    public var speedKmh: Double
    public var targetSpeedKmh: Double
    public var distanceKm: Double
    public var steps: Int
    public var calories: Int
    public var durationSec: Int
    public var unitMode: UnitMode
    public var maxSpeedKmh: Double
    public var serial: String
    public var rawHex: String
    public var timestamp: Double

    public init(
        beltState: BeltState,
        speedKmh: Double,
        targetSpeedKmh: Double,
        distanceKm: Double,
        steps: Int,
        calories: Int,
        durationSec: Int,
        unitMode: UnitMode,
        maxSpeedKmh: Double,
        serial: String,
        rawHex: String,
        timestamp: Double
    ) {
        self.beltState = beltState
        self.speedKmh = speedKmh
        self.targetSpeedKmh = targetSpeedKmh
        self.distanceKm = distanceKm
        self.steps = steps
        self.calories = calories
        self.durationSec = durationSec
        self.unitMode = unitMode
        self.maxSpeedKmh = maxSpeedKmh
        self.serial = serial
        self.rawHex = rawHex
        self.timestamp = timestamp
    }

    public var speedMph: Double {
        roundTo(speedKmh / DeerRunProtocol.kmhPerMph, places: 2)
    }

    public var targetSpeedMph: Double {
        roundTo(targetSpeedKmh / DeerRunProtocol.kmhPerMph, places: 2)
    }

    public var distanceMi: Double {
        roundTo(distanceKm / DeerRunProtocol.kmhPerMph, places: 3)
    }

    public var maxSpeedMph: Double {
        roundTo(maxSpeedKmh / DeerRunProtocol.kmhPerMph, places: 1)
    }

    private func roundTo(_ value: Double, places: Int) -> Double {
        let factor = pow(10.0, Double(places))
        return (value * factor).rounded() / factor
    }
}

extension Data {
    public var hexString: String {
        map { String(format: "%02x", $0) }.joined()
    }

    public init?(hexString: String) {
        let cleaned = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleaned.count.isMultiple(of: 2) else { return nil }
        var data = Data(capacity: cleaned.count / 2)
        var index = cleaned.startIndex
        while index < cleaned.endIndex {
            let next = cleaned.index(index, offsetBy: 2)
            guard let byte = UInt8(cleaned[index..<next], radix: 16) else { return nil }
            data.append(byte)
            index = next
        }
        self = data
    }
}
