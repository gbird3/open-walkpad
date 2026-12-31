import Foundation
import Testing
@testable import PadSession
import DeerRunProtocol

@Suite("Step count fallback")
struct StepCountTests {
    @Test("pad steps are used when the pad reports them")
    func padStepsWin() {
        let resolved = StepCount.resolve(padSteps: 120, walkDistanceMeters: 80, strideMeters: 0.75)
        #expect(resolved == ResolvedSteps(count: 120, source: .pad))
    }

    @Test("zero pad steps with distance become estimated steps from stride length")
    func estimatesWhenPadReportsZero() {
        let resolved = StepCount.resolve(padSteps: 0, walkDistanceMeters: 762, strideMeters: 0.762)
        #expect(resolved == ResolvedSteps(count: 1000, source: .estimated))
    }

    @Test("height derives stride length with the walking ratio")
    func strideFromHeight() {
        let stride = StepCount.strideMeters(fromHeightMeters: 1.778)
        #expect(abs(stride - 0.73787) < 0.0001)
    }

    @Test("walk distance uses the gain since the walk started")
    func walkDistanceUsesDelta() {
        #expect(StepCount.walkDistanceMeters(currentKm: 0.869, baselineKm: 0.800) == 69)
        #expect(StepCount.walkDistanceMeters(currentKm: 0.040, baselineKm: 0.869) == 40)
    }

    @Test("a frame with distance and zero step bytes still decodes steps as zero")
    func zeroStepBytesStayZero() throws {
        var bytes = try #require(Data(hexString: "6635000708070800000334000000000006e4002a0019d93000008817700000004445455252554e53455249414c313233000000ba43"))
        bytes[14] = 0
        bytes[15] = 0
        bytes[16] = 0
        bytes[17] = 0
        var checksum: UInt8 = 0
        for index in 1..<(bytes.count - 2) {
            checksum ^= bytes[index]
        }
        bytes[bytes.count - 2] = checksum
        let status = try #require(DeerRunProtocol.parseNotification(bytes))
        #expect(status.distanceKm == 0.82)
        #expect(status.steps == 0)
    }
}
