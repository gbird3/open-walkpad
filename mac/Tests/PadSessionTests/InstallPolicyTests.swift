import Testing
@testable import PadSession

@Suite("Applications install prompt")
struct InstallPolicyTests {
    @Test("prompt only outside Applications, and defer while the belt is moving")
    func promptRules() {
        #expect(
            InstallPolicy.decision(
                bundlePath: "/Applications/Open Walkpad.app",
                dontAskAgain: false,
                beltState: .stopped
            ) == .skip
        )
        #expect(
            InstallPolicy.decision(
                bundlePath: "/Users/greg/Downloads/Open Walkpad.app",
                dontAskAgain: true,
                beltState: .stopped
            ) == .skip
        )
        #expect(
            InstallPolicy.decision(
                bundlePath: "/Users/greg/Downloads/Open Walkpad.app",
                dontAskAgain: false,
                beltState: .running
            ) == .deferUntilBeltStops
        )
        #expect(
            InstallPolicy.decision(
                bundlePath: "/Users/greg/Downloads/Open Walkpad.app",
                dontAskAgain: false,
                beltState: .starting
            ) == .deferUntilBeltStops
        )
        #expect(
            InstallPolicy.decision(
                bundlePath: "/Volumes/Open Walkpad/Open Walkpad.app",
                dontAskAgain: false,
                beltState: .stopped
            ) == .prompt
        )
    }
}
