import Testing
@testable import PadSession

@Suite("Quit policy")
struct SettingsQuitTests {
    @Test("quitting while the belt is moving warns instead of quitting silently")
    func quitWarnsWhenBeltMayMove() {
        #expect(QuitPolicy.decision(beltState: .running) == .warnBeltMayKeepMoving)
        #expect(QuitPolicy.decision(beltState: .starting) == .warnBeltMayKeepMoving)
        #expect(QuitPolicy.decision(beltState: .paused) == .warnBeltMayKeepMoving)
        #expect(QuitPolicy.decision(beltState: .stopped) == .quitNow)
        #expect(QuitPolicy.decision(beltState: nil) == .quitNow)
    }
}
