import Foundation
import Testing
@testable import DeerRunProtocol

@Suite("DeerRun 0xFBA0 command packets")
struct CommandPacketTests {
    @Test("heartbeat bytes match the pinned fixture")
    func heartbeatBytes() {
        #expect(DeerRunProtocol.heartbeatPacket.hexString == "6a05fdf843")
    }

    @Test("stop, pause, and start emit the pinned Python and JavaScript bytes")
    func pinnedControlPackets() {
        #expect(
            DeerRunProtocol.makeCommandPacket(command: DeerRunProtocol.commandStop).hexString
                == "6a1700000000000001005000080000000dba9d76effd43"
        )
        #expect(
            DeerRunProtocol.makeCommandPacket(command: DeerRunProtocol.commandPause).hexString
                == "6a17000000000000010050000a0000000dba9d76efff43"
        )
        #expect(
            DeerRunProtocol.makeCommandPacket(command: DeerRunProtocol.commandStartSetSpeed).hexString
                == "6a17000000000000010050000c0000000dba9d76eff943"
        )
    }

    @Test("set speed encodes thousandths of km/h")
    func setSpeedBytes() {
        #expect(
            DeerRunProtocol.makeCommandPacket(
                command: DeerRunProtocol.commandStartSetSpeed,
                speedKmh: 2.4
            ).hexString == "6a17000000000960050050000c0000000dba9d76ef9443"
        )
        #expect(
            DeerRunProtocol.makeCommandPacket(
                command: DeerRunProtocol.commandStartSetSpeed,
                speedKmh: 1.0
            ).hexString == "6a170000000003e8050050000c0000000dba9d76ef1643"
        )
        #expect(
            DeerRunProtocol.makeCommandPacket(
                command: DeerRunProtocol.commandStartSetSpeed,
                speedKmh: 6.0
            ).hexString == "6a17000000001770050050000c0000000dba9d76ef9a43"
        )
    }

    @Test("speed is clamped to 1.0 through 6.0 km/h")
    func speedClamping() {
        let low = DeerRunProtocol.makeCommandPacket(
            command: DeerRunProtocol.commandStartSetSpeed,
            speedKmh: 0.5
        )
        let high = DeerRunProtocol.makeCommandPacket(
            command: DeerRunProtocol.commandStartSetSpeed,
            speedKmh: 9.0
        )
        #expect(low.hexString == "6a170000000003e8050050000c0000000dba9d76ef1643")
        #expect(high.hexString == "6a17000000001770050050000c0000000dba9d76ef9a43")
    }

    @Test("km/h display clears the mph flag without changing other fields")
    func kmhDisplayFlag() {
        #expect(
            DeerRunProtocol.makeCommandPacket(
                command: DeerRunProtocol.commandStartSetSpeed,
                speedKmh: 2.4,
                mphDisplay: false
            ).hexString == "6a1700000000096005005000040000000dba9d76ef9c43"
        )
    }

    @Test("weight is clamped to 30 through 200 kg")
    func weightClamping() {
        #expect(
            DeerRunProtocol.makeCommandPacket(
                command: DeerRunProtocol.commandStartSetSpeed,
                speedKmh: 2.4,
                weightKg: 10
            ).hexString == "6a1700000000096005001e000c0000000dba9d76efda43"
        )
        #expect(
            DeerRunProtocol.makeCommandPacket(
                command: DeerRunProtocol.commandStartSetSpeed,
                speedKmh: 2.4,
                weightKg: 250
            ).hexString == "6a170000000009600500c8000c0000000dba9d76ef0c43"
        )
    }

    @Test("every command packet is 23 bytes with header, checksum, and trailer")
    func packetLayout() {
        let packet = DeerRunProtocol.makeCommandPacket(
            command: DeerRunProtocol.commandStartSetSpeed,
            speedKmh: 2.4
        )
        #expect(packet.count == 23)
        #expect(packet[0] == 0x6A)
        #expect(packet[1] == 0x17)
        #expect(packet[22] == 0x43)
        var checksum: UInt8 = 0
        for i in 1...20 {
            checksum ^= packet[i]
        }
        #expect(packet[21] == checksum)
    }
}
