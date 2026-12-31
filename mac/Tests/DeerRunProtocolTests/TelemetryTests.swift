import Foundation
import Testing
@testable import DeerRunProtocol

@Suite("DeerRun 0xFBA0 telemetry frames")
struct TelemetryTests {
    @Test("a 0x66 mph running frame decodes speed, stats, serial, and belt state")
    func decodeRunningMphFrame() throws {
        let data = try #require(Data(hexString: "6635000708070800000334000000000006e4002a0019d93000008817700000004445455252554e53455249414c313233000000ba43"))
        let status = try #require(DeerRunProtocol.parseNotification(data))
        #expect(status.beltState == .running)
        #expect(status.speedKmh == 1.8)
        #expect(status.targetSpeedKmh == 1.8)
        #expect(status.distanceKm == 0.82)
        #expect(status.steps == 1764)
        #expect(status.calories == 42)
        #expect(status.durationSec == 1694)
        #expect(status.unitMode == .mph)
        #expect(status.maxSpeedKmh == 6.0)
        #expect(status.serial == "DEERRUNSERIAL123")
        #expect(status.speedMph == 1.12)
        #expect(status.distanceMi == 0.51)
    }

    @Test("a 0x67 frame decodes without a serial")
    func decode67Frame() throws {
        let data = try #require(Data(hexString: "6741000708070800000334000000000006e4002a0019d9300000081770000000000000000000000000000000000000000000000000000000000000000000002143"))
        let status = try #require(DeerRunProtocol.parseNotification(data))
        #expect(status.beltState == .running)
        #expect(status.unitMode == .kmh)
        #expect(status.serial == "")
        #expect(status.speedKmh == 1.8)
    }

    @Test("belt state bits map to stopped, starting, running, and paused")
    func beltStateBits() throws {
        let cases: [(String, BeltState, UnitMode)] = [
            ("6635000708070800000334000000000006e4002a0019d93000000017700000004445455252554e53455249414c3132330000003243", .stopped, .kmh),
            ("6635000708070800000334000000000006e4002a0019d93000001817700000004445455252554e53455249414c3132330000002a43", .starting, .kmh),
            ("6635000708070800000334000000000006e4002a0019d93000000817700000004445455252554e53455249414c3132330000003a43", .running, .kmh),
            ("6635000708070800000334000000000006e4002a0019d93000001017700000004445455252554e53455249414c3132330000002243", .paused, .kmh),
            ("6635000708070800000334000000000006e4002a0019d93000009017700000004445455252554e53455249414c313233000000a243", .paused, .mph),
        ]
        for (hex, belt, unit) in cases {
            let data = try #require(Data(hexString: hex))
            let status = try #require(DeerRunProtocol.parseNotification(data))
            #expect(status.beltState == belt)
            #expect(status.unitMode == unit)
        }
    }

    @Test("max speed is taken from the frame only when it is in range")
    func maxSpeedRange() throws {
        let tooLow = try #require(Data(hexString: "6635000708070800000334000000000006e4002a0019d93000008803e80000004445455252554e53455249414c3132330000003643"))
        let inRange = try #require(Data(hexString: "6635000708070800000334000000000006e4002a0019d9300000881b580000004445455252554e53455249414c3132330000009e43"))
        #expect(DeerRunProtocol.parseNotification(tooLow)?.maxSpeedKmh == 6.0)
        #expect(DeerRunProtocol.parseNotification(inRange)?.maxSpeedKmh == 7.0)
    }

    @Test("short frames, bad headers, bad checksums, and bad trailers decode as empty")
    func invalidFramesDecodeAsEmpty() throws {
        let valid = try #require(Data(hexString: "6635000708070800000334000000000006e4002a0019d93000008817700000004445455252554e53455249414c313233000000ba43"))
        #expect(DeerRunProtocol.parseNotification(valid.prefix(20)) == nil)

        var badHeader = valid
        badHeader[0] = 0x65
        #expect(DeerRunProtocol.parseNotification(badHeader) == nil)

        var badChecksum = valid
        badChecksum[badChecksum.count - 2] ^= 0xFF
        #expect(DeerRunProtocol.parseNotification(badChecksum) == nil)

        var badTrailer = valid
        badTrailer[badTrailer.count - 1] = 0x00
        #expect(DeerRunProtocol.parseNotification(badTrailer) == nil)
    }
}
