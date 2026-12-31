import Foundation
import DeerRunProtocol

public struct WalkSession: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var startedAt: Date
    public var endedAt: Date?
    public var durationSec: Int
    public var distanceMi: Double
    public var steps: Int
    public var stepSource: StepSource
    public var calories: Int
    public var avgSpeedMph: Double

    public init(
        id: String,
        startedAt: Date,
        endedAt: Date? = nil,
        durationSec: Int,
        distanceMi: Double,
        steps: Int,
        stepSource: StepSource = .pad,
        calories: Int,
        avgSpeedMph: Double
    ) {
        self.id = id
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.durationSec = durationSec
        self.distanceMi = distanceMi
        self.steps = steps
        self.stepSource = stepSource
        self.calories = calories
        self.avgSpeedMph = avgSpeedMph
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        startedAt = try container.decode(Date.self, forKey: .startedAt)
        endedAt = try container.decodeIfPresent(Date.self, forKey: .endedAt)
        durationSec = try container.decode(Int.self, forKey: .durationSec)
        distanceMi = try container.decode(Double.self, forKey: .distanceMi)
        steps = try container.decode(Int.self, forKey: .steps)
        stepSource = try container.decodeIfPresent(StepSource.self, forKey: .stepSource) ?? .pad
        calories = try container.decode(Int.self, forKey: .calories)
        avgSpeedMph = try container.decode(Double.self, forKey: .avgSpeedMph)
    }
}

/// One open walk. Pause and a Bluetooth drop keep the same session. Stop saves it.
public struct SessionLedger: Equatable, Sendable {
    public var open: WalkSession?
    public private(set) var saved: [WalkSession]

    private var speedSum = 0.0
    private var speedSamples = 0
    private var baselineDistanceKm = 0.0
    public var strideMeters = StepCount.defaultStrideMeters

    public init(saved: [WalkSession] = []) {
        self.saved = saved
    }

    /// Returns the session that Stop just saved, if any.
    @discardableResult
    public mutating func observe(status: TreadmillStatus, at date: Date) -> WalkSession? {
        switch status.beltState {
        case .running, .starting:
            if open == nil {
                begin(status: status, at: date)
            } else {
                update(status: status)
            }
            return nil
        case .paused:
            if open != nil {
                update(status: status)
            }
            return nil
        case .stopped:
            guard open != nil else { return nil }
            update(status: status)
            return finish(at: date)
        }
    }

    /// A drop does not end the walk and does not report the belt as stopped.
    public mutating func noteDisconnect() {
        // Keep the open session. The next Stop still saves it.
    }

    private mutating func begin(status: TreadmillStatus, at date: Date) {
        speedSum = 0
        speedSamples = 0
        baselineDistanceKm = status.distanceKm
        open = WalkSession(
            id: String(Int(date.timeIntervalSince1970 * 1000)),
            startedAt: date,
            durationSec: 0,
            distanceMi: 0,
            steps: 0,
            calories: 0,
            avgSpeedMph: 0
        )
        update(status: status)
    }

    private mutating func update(status: TreadmillStatus) {
        guard var session = open else { return }
        session.durationSec = max(session.durationSec, status.durationSec)
        let walkMeters = StepCount.walkDistanceMeters(currentKm: status.distanceKm, baselineKm: baselineDistanceKm)
        let resolved = StepCount.resolve(
            padSteps: status.steps,
            walkDistanceMeters: walkMeters,
            strideMeters: strideMeters
        )
        session.steps = max(session.steps, resolved.count)
        if resolved.source == .estimated {
            session.stepSource = .estimated
        } else if status.steps > 0 {
            session.stepSource = .pad
        }
        session.calories = max(session.calories, status.calories)
        session.distanceMi = max(session.distanceMi, status.distanceMi)
        if status.speedMph > 0 {
            speedSum += status.speedMph
            speedSamples += 1
            session.avgSpeedMph = (speedSum / Double(speedSamples) * 100).rounded() / 100
        }
        open = session
    }

    private mutating func finish(at date: Date) -> WalkSession? {
        guard var session = open else { return nil }
        open = nil
        session.endedAt = date
        guard session.durationSec >= 5 || session.distanceMi >= 0.003 || session.steps > 0 else {
            return nil
        }
        saved.insert(session, at: 0)
        if saved.count > 200 {
            saved = Array(saved.prefix(200))
        }
        return session
    }
}

public enum ReconnectPolicy {
    public static let maxAttempts = 5

    public static func packetsIssuedOnReconnect() -> [Data] {
        PadSession.packetsIssuedOnConnect()
    }

    public static func reconnectStartsBelt() -> Bool {
        PadSession.connectStartsBelt()
    }

    public static func shouldAttempt(
        autoReconnect: Bool,
        hasSavedPad: Bool,
        cancelled: Bool,
        attemptsMade: Int
    ) -> Bool {
        autoReconnect && hasSavedPad && !cancelled && attemptsMade < maxAttempts
    }
}
