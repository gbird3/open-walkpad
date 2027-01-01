import Foundation
import Testing
@testable import PadSession
import DeerRunProtocol

@Suite("Mac popover controls by belt state")
struct PopoverControlsTests {
    @Test("disconnected shows Connect and hides Stop when the last belt state is stopped")
    func disconnectedStoppedShowsConnect() {
        let layout = PopoverControls.layout(
            phase: .disconnected,
            beltState: .stopped,
            speedKmh: 0
        )
        #expect(layout.primary == .connect)
        #expect(layout.showsStop == false)
        #expect(layout.primaryEnabled == true)
        #expect(layout.stopEnabled == false)
    }

    @Test("disconnected after a run keeps Stop visible and disabled")
    func disconnectedRunningKeepsStop() {
        let layout = PopoverControls.layout(
            phase: .disconnected,
            beltState: .running,
            speedKmh: 2.9
        )
        #expect(layout.primary == .connect)
        #expect(layout.showsStop == true)
        #expect(layout.stopEnabled == false)
        #expect(PadSession.beltStateAfterDisconnect(previous: .running) == .running)
        #expect(PadSession.disconnectReportsBeltStopped(previous: .running) == false)
    }

    @Test("connecting and reconnecting never map to Start")
    func connectNeverMapsToStart() {
        for phase: ConnectionPhase in [.connecting, .scanning, .reconnecting, .idle] {
            let layout = PopoverControls.layout(phase: phase, beltState: .stopped, speedKmh: 0)
            #expect(layout.primary == .connect)
            #expect(layout.primary != .start)
            #expect(layout.showsStop == false)
        }
        #expect(PadSession.connectStartsBelt() == false)
    }

    @Test("stopped and idle show one Start button")
    func stoppedShowsStart() {
        let layout = PopoverControls.layout(
            phase: .connected,
            beltState: .stopped,
            speedKmh: 0
        )
        #expect(layout.primary == .start)
        #expect(layout.showsStop == false)
        #expect(layout.isSplit == false)
        #expect(layout.primaryEnabled == true)
    }

    @Test("running splits into Pause and Stop")
    func runningSplitsPauseAndStop() {
        let layout = PopoverControls.layout(
            phase: .connected,
            beltState: .running,
            speedKmh: 2.9
        )
        #expect(layout.primary == .pause)
        #expect(layout.showsStop == true)
        #expect(layout.isSplit == true)
        #expect(layout.stopEnabled == true)
    }

    @Test("starting keeps Pause and Stop visible")
    func startingShowsPauseAndStop() {
        let layout = PopoverControls.layout(
            phase: .connected,
            beltState: .starting,
            speedKmh: 1.0
        )
        #expect(layout.primary == .pause)
        #expect(layout.showsStop == true)
    }

    @Test("paused splits into Resume and Stop")
    func pausedSplitsResumeAndStop() {
        let layout = PopoverControls.layout(
            phase: .connected,
            beltState: .paused,
            speedKmh: 0
        )
        #expect(layout.primary == .resume)
        #expect(layout.showsStop == true)
        #expect(layout.isSplit == true)
    }

    @Test("unknown connected state shows Stop")
    func unknownConnectedShowsStop() {
        let layout = PopoverControls.layout(
            phase: .connected,
            beltState: nil,
            speedKmh: 0
        )
        #expect(layout.showsStop == true)
        #expect(layout.primary != .start)
        #expect(layout.stopEnabled == true)
    }

    @Test("speed above zero shows Stop even if the belt reports stopped")
    func speedAboveZeroShowsStop() {
        let layout = PopoverControls.layout(
            phase: .connected,
            beltState: .stopped,
            speedKmh: 1.6
        )
        #expect(layout.showsStop == true)
        #expect(layout.primary != .start)
        #expect(layout.stopEnabled == true)
    }

    @Test("Start pending shows Stop before the pad confirms running")
    func startPendingShowsStop() {
        let layout = PopoverControls.layout(
            phase: .connected,
            beltState: .stopped,
            speedKmh: 0,
            startPending: true
        )
        #expect(layout.primary == .pause)
        #expect(layout.showsStop == true)
    }

    @Test("Stop pending keeps Stop visible until the pad reports stopped")
    func stopPendingKeepsStop() {
        let layout = PopoverControls.layout(
            phase: .connected,
            beltState: .running,
            speedKmh: 2.9,
            stopPending: true
        )
        #expect(layout.showsStop == true)
        #expect(layout.stopEnabled == true)
    }
}
