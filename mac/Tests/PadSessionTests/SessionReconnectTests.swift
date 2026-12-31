import Foundation
import Testing
@testable import PadSession
import DeerRunProtocol

@Suite("Walk sessions and reconnect")
struct SessionReconnectTests {
    @Test("pause keeps one session open and stop saves it")
    func pauseDoesNotSplitSession() {
        var ledger = SessionLedger()
        let start = Date(timeIntervalSince1970: 1_000)
        ledger.observe(status: status(.running, duration: 10, steps: 20, distanceKm: 0.02), at: start)
        let sessionID = ledger.open?.id
        ledger.observe(status: status(.paused, duration: 40, steps: 80, distanceKm: 0.08), at: start.addingTimeInterval(30))
        #expect(ledger.open?.id == sessionID)
        #expect(ledger.saved.isEmpty)
        ledger.observe(status: status(.running, duration: 50, steps: 100, distanceKm: 0.10), at: start.addingTimeInterval(40))
        #expect(ledger.open?.id == sessionID)
        let saved = ledger.observe(status: status(.stopped, duration: 70, steps: 140, distanceKm: 0.14), at: start.addingTimeInterval(60))
        #expect(saved?.id == sessionID)
        #expect(ledger.open == nil)
        #expect(ledger.saved.count == 1)
        #expect(ledger.saved[0].steps == 140)
        #expect(ledger.saved[0].durationSec == 70)
    }

    @Test("a disconnect keeps the open session and does not save it as stopped")
    func disconnectKeepsOpenSession() {
        var ledger = SessionLedger()
        ledger.observe(status: status(.running, duration: 12, steps: 30, distanceKm: 0.03), at: Date(timeIntervalSince1970: 2_000))
        ledger.noteDisconnect()
        #expect(ledger.open != nil)
        #expect(ledger.saved.isEmpty)
        #expect(PadSession.beltStateAfterDisconnect(previous: .running) == .running)
    }

    @Test("reconnect writes only the heartbeat and never a start packet")
    func reconnectNeverStartsBelt() {
        #expect(ReconnectPolicy.packetsIssuedOnReconnect() == [DeerRunProtocol.heartbeatPacket])
        #expect(ReconnectPolicy.reconnectStartsBelt() == false)
        #expect(ReconnectPolicy.maxAttempts == 5)
        #expect(ReconnectPolicy.shouldAttempt(autoReconnect: true, hasSavedPad: true, cancelled: false, attemptsMade: 0))
        #expect(ReconnectPolicy.shouldAttempt(autoReconnect: true, hasSavedPad: true, cancelled: false, attemptsMade: 5) == false)
        #expect(ReconnectPolicy.shouldAttempt(autoReconnect: false, hasSavedPad: true, cancelled: false, attemptsMade: 0) == false)
        #expect(ReconnectPolicy.shouldAttempt(autoReconnect: true, hasSavedPad: true, cancelled: true, attemptsMade: 1) == false)
    }

    private func status(_ belt: BeltState, duration: Int, steps: Int, distanceKm: Double) -> TreadmillStatus {
        TreadmillStatus(
            beltState: belt,
            speedKmh: belt == .running ? 2.0 : 0,
            targetSpeedKmh: 2.0,
            distanceKm: distanceKm,
            steps: steps,
            calories: steps / 20,
            durationSec: duration,
            unitMode: .mph,
            maxSpeedKmh: 6,
            serial: "",
            rawHex: "",
            timestamp: 0
        )
    }
}
