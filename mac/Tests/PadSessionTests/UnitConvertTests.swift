import Foundation
import Testing
@testable import PadSession

@Suite("Units and height")
struct UnitConvertTests {
    @Test("1.8 mph stays 1.8 after a round trip through km/h")
    func speedRoundTripDoesNotDrift() {
        let kmh = UnitConvert.kmh(fromMph: 1.8)
        #expect(UnitConvert.displaySpeed(kmh: kmh, units: .imperial) == 1.8)
        #expect(UnitConvert.formatSpeed(kmh: kmh, units: .imperial) == "1.8 mph")
        #expect(UnitConvert.formatSpeed(kmh: kmh, units: .metric) == "2.9 km/h")
        #expect(UnitConvert.displaySpeed(kmh: kmh, units: .imperial) == 1.8)
    }

    @Test("distance displays to 0.01 in miles or kilometers")
    func distanceRounding() {
        let km = UnitConvert.km(fromMiles: 0.82)
        #expect(UnitConvert.formatDistance(km: km, units: .imperial) == "0.82 mi")
        #expect(UnitConvert.formatDistance(km: km, units: .metric) == "1.32 km")
    }

    @Test("five foot ten parses to the same height as 178 centimeters")
    func heightParsing() {
        let imperial = UnitConvert.heightMeters(feet: 5, inches: 10)
        #expect(imperial != nil)
        #expect(abs((imperial ?? 0) - 1.778) < 0.0001)
        #expect(UnitConvert.heightMeters(centimeters: 178) == 1.78)
        #expect(UnitConvert.feetAndInches(fromMeters: 1.778) == (5, 10))
        #expect(UnitConvert.centimeters(fromMeters: 1.78) == 178)
    }

    @Test("height fields reject values outside the walking range")
    func heightBounds() {
        #expect(UnitConvert.heightMeters(feet: 2, inches: 0) == nil)
        #expect(UnitConvert.heightMeters(feet: 5, inches: 12) == nil)
        #expect(UnitConvert.heightMeters(centimeters: 80) == nil)
        #expect(UnitConvert.heightMeters(centimeters: 240) == nil)
    }

    @Test("US locale starts Imperial and a metric locale starts Metric")
    func localeDefault() {
        #expect(DisplayUnits.fromLocale(Locale(identifier: "en_US")) == .imperial)
        #expect(DisplayUnits.fromLocale(Locale(identifier: "fr_FR")) == .metric)
    }

    @Test("stride displays in inches or centimeters and round-trips through meters")
    func strideConversion() {
        let meters = 1.778 * 0.415
        #expect(UnitConvert.displayStride(meters: meters, units: .imperial) == 29.1)
        #expect(UnitConvert.displayStride(meters: meters, units: .metric) == 73.8)
        let fromInches = UnitConvert.meters(fromDisplayStride: 29.1, units: .imperial)
        #expect(abs(UnitConvert.displayStride(meters: fromInches, units: .imperial) - 29.1) < 0.05)
        let fromCm = UnitConvert.meters(fromDisplayStride: 73.8, units: .metric)
        #expect(abs(UnitConvert.displayStride(meters: fromCm, units: .metric) - 73.8) < 0.05)
    }
}
