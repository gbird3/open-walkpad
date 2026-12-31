import Foundation
import Testing
@testable import PadSession
import DeerRunProtocol

@Suite("Mac belt controls")
struct BeltControlTests {
    @Test("start, pause, and stop use the Python and JavaScript packets")
    func controlPacketsMatchBridge() {
        #expect(BeltControl.startPacket(mphDisplay: true).hexString == "6a17000000000000010050000c0000000dba9d76eff943")
        #expect(BeltControl.pausePacket(mphDisplay: true).hexString == "6a17000000000000010050000a0000000dba9d76efff43")
        #expect(BeltControl.stopPacket(mphDisplay: true).hexString == "6a1700000000000001005000080000000dba9d76effd43")
    }

    @Test("preset and step speeds encode the same set-speed bytes as the bridge")
    func speedPacketsMatchBridge() {
        #expect(BeltControl.speedPacket(mph: 1.2, mphDisplay: true).hexString == "6a1700000000078b050050000c0000000dba9d76ef7143")
        #expect(BeltControl.speedPacket(mph: 1.8, mphDisplay: true).hexString == "6a17000000000b51050050000c0000000dba9d76efa743")
        #expect(BeltControl.speedPacket(mph: 2.2, mphDisplay: true).hexString == "6a17000000000dd5050050000c0000000dba9d76ef2543")
        #expect(BeltControl.speedPacket(mph: 2.6, mphDisplay: true).hexString == "6a17000000001058050050000c0000000dba9d76efb543")
    }

    @Test("speed steps by 0.1 mph and clamps without wrapping")
    func speedStepsClamp() {
        let limits = BeltControl.mphLimits(maxSpeedKmh: 6.0)
        #expect(limits.min == 0.6)
        #expect(limits.max == 3.7)
        #expect(BeltControl.steppedMph(1.8, delta: 0.1, minMph: limits.min, maxMph: limits.max) == 1.9)
        #expect(BeltControl.steppedMph(1.8, delta: -0.1, minMph: limits.min, maxMph: limits.max) == 1.7)
        #expect(BeltControl.steppedMph(limits.min, delta: -0.1, minMph: limits.min, maxMph: limits.max) == limits.min)
        #expect(BeltControl.steppedMph(limits.max, delta: 0.1, minMph: limits.min, maxMph: limits.max) == limits.max)
    }

    @Test("a preset or speed tap while stopped does not emit a start packet")
    func stoppedSpeedChangeDoesNotStart() {
        #expect(BeltControl.speedChangePacket(mph: 1.8, beltState: .stopped, mphDisplay: true) == nil)
        #expect(BeltControl.speedChangePacket(mph: 1.8, beltState: nil, mphDisplay: true) == nil)
        let running = BeltControl.speedChangePacket(mph: 1.8, beltState: .running, mphDisplay: true)
        #expect(running?.hexString == "6a17000000000b51050050000c0000000dba9d76efa743")
    }

    @Test("Stop stays ahead of a queued speed command")
    func stopBeatsQueuedSpeed() {
        var mailbox = CommandMailbox()
        mailbox.enqueue(BeltControl.speedPacket(mph: 1.8, mphDisplay: true))
        mailbox.enqueueStop()
        #expect(mailbox.nextWrite() == BeltControl.stopPacket(mphDisplay: true))
    }
}
