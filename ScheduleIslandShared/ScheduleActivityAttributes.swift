import Foundation

#if canImport(ActivityKit)
import ActivityKit
#endif

/// Shared Live Activity payload (iOS ActivityKit + in-app preview on all platforms).
public struct ScheduleLiveContentState: Codable, Hashable, Sendable {
    public var currentBlockId: UUID?
    public var currentTitle: String
    public var currentStartLabel: String
    public var nextTitle: String?
    public var nextStartLabel: String?
    public var periodStart: Date
    public var periodEnd: Date
    public var segmentColors: [String]
    public var activeSegmentIndex: Int
    public var segmentProgress: Double

    public init(
        currentBlockId: UUID? = nil,
        currentTitle: String,
        currentStartLabel: String,
        nextTitle: String? = nil,
        nextStartLabel: String? = nil,
        periodStart: Date,
        periodEnd: Date,
        segmentColors: [String],
        activeSegmentIndex: Int,
        segmentProgress: Double
    ) {
        self.currentBlockId = currentBlockId
        self.currentTitle = currentTitle
        self.currentStartLabel = currentStartLabel
        self.nextTitle = nextTitle
        self.nextStartLabel = nextStartLabel
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.segmentColors = segmentColors
        self.activeSegmentIndex = activeSegmentIndex
        self.segmentProgress = segmentProgress
    }
}

#if canImport(ActivityKit)
public struct ScheduleActivityAttributes: ActivityAttributes {
    public typealias ContentState = ScheduleLiveContentState

    public var planTitle: String
    public var planId: UUID

    public init(planTitle: String, planId: UUID) {
        self.planTitle = planTitle
        self.planId = planId
    }
}
#endif
