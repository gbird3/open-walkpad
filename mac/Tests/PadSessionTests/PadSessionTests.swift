import Foundation
import Testing
@testable import PadSession
import DeerRunProtocol

@Suite("Pad session safety")
struct PadSessionTests {
    @Test("connecting issues a heartbeat and never a start command")
    func connectNeverStartsBelt() {
        #expect(PadSession.connectStartsBelt() == false)
        #expect(PadSession.packetsIssuedOnConnect() == [DeerRunProtocol.heartbeatPacket])
        for packet in PadSession.packetsIssuedOnConnect() {
            if packet.count == 23 {
                #expect((packet[12] & 0xF7) != DeerRunProtocol.commandStartSetSpeed)
            }
        }
    }

    @Test("a disconnect keeps the last belt state and does not report stopped")
    func disconnectDoesNotReportStopped() {
        #expect(PadSession.beltStateAfterDisconnect(previous: .running) == .running)
        #expect(PadSession.beltStateAfterDisconnect(previous: .paused) == .paused)
        #expect(PadSession.beltStateAfterDisconnect(previous: .starting) == .starting)
        #expect(PadSession.disconnectReportsBeltStopped(previous: .running) == false)
        #expect(PadSession.disconnectReportsBeltStopped(previous: .paused) == false)
        #expect(PadSession.beltStateAfterDisconnect(previous: nil) == nil)
    }

    @Test("Stop is the next write even when another command is already queued")
    func stopTakesPriority() {
        var mailbox = CommandMailbox()
        mailbox.enqueue(
            DeerRunProtocol.makeCommandPacket(
                command: DeerRunProtocol.commandStartSetSpeed,
                speedKmh: 2.4
            )
        )
        mailbox.enqueueStop()
        let first = mailbox.nextWrite()
        #expect(first.hexString == "6a1700000000000001005000080000000dba9d76effd43")
        #expect(mailbox.nextWrite() == DeerRunProtocol.heartbeatPacket)
    }

    @Test("a later start cannot replace a queued Stop")
    func startCannotOverrideQueuedStop() {
        var mailbox = CommandMailbox()
        mailbox.enqueueStop()
        mailbox.enqueue(
            DeerRunProtocol.makeCommandPacket(
                command: DeerRunProtocol.commandStartSetSpeed,
                speedKmh: 2.4
            )
        )
        #expect(mailbox.nextWrite().hexString == "6a1700000000000001005000080000000dba9d76effd43")
    }

    @Test("menu bar icon follows idle, connecting, running, paused, and disconnected")
    func menuBarIconStates() {
        #expect(PadSession.menuBarIconState(for: PadSessionSnapshot(phase: .idle)) == .idle)
        #expect(PadSession.menuBarIconState(for: PadSessionSnapshot(phase: .connecting)) == .connecting)
        #expect(
            PadSession.menuBarIconState(
                for: PadSessionSnapshot(phase: .connected, lastBeltState: .running)
            ) == .running
        )
        #expect(
            PadSession.menuBarIconState(
                for: PadSessionSnapshot(phase: .connected, lastBeltState: .paused)
            ) == .paused
        )
        #expect(PadSession.menuBarIconState(for: PadSessionSnapshot(phase: .disconnected)) == .disconnected)
        #expect(
            PadSession.menuBarIconState(
                for: PadSessionSnapshot(phase: .idle, bluetoothAvailable: false)
            ) == .disconnected
        )
    }

    @Test("the popover top sits on the status item bottom with no gap")
    func popoverAttachesUnderStatusItem() {
        let status = CGRect(x: 1000, y: 876, width: 36, height: 24)
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let panel = PopoverPlacement.frame(
            statusItemFrame: status,
            panelSize: CGSize(width: 316, height: 560),
            screenFrame: screen
        )
        #expect(PopoverPlacement.gapBelowStatusItem(statusItemFrame: status, panelFrame: panel) == 0)
        #expect(panel.maxY == status.minY)
        #expect(panel.midX == status.midX)
    }
}
