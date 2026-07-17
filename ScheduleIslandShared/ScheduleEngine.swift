import Foundation

public struct ScheduleBlockSnapshot: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var subtitle: String?
    public var startHour: Int
    public var startMinute: Int
    public var endHour: Int
    public var endMinute: Int
    public var colorToken: String
    public var notifyOnStart: Bool
    public var notifyMinutesBefore: Int

    public init(
        id: UUID = UUID(),
        title: String,
        subtitle: String? = nil,
        startHour: Int,
        startMinute: Int,
        endHour: Int,
        endMinute: Int,
        colorToken: String,
        notifyOnStart: Bool = true,
        notifyMinutesBefore: Int = 0
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
        self.colorToken = colorToken
        self.notifyOnStart = notifyOnStart
        self.notifyMinutesBefore = notifyMinutesBefore
    }

    public func startDate(on day: Date, calendar: Calendar = .current) -> Date {
        date(hour: startHour, minute: startMinute, on: day, calendar: calendar)
    }

    public func endDate(on day: Date, calendar: Calendar = .current) -> Date {
        date(hour: endHour, minute: endMinute, on: day, calendar: calendar)
    }

    private func date(hour: Int, minute: Int, on day: Date, calendar: Calendar) -> Date {
        var comps = calendar.dateComponents([.year, .month, .day], from: day)
        comps.hour = hour
        comps.minute = minute
        comps.second = 0
        return calendar.date(from: comps) ?? day
    }
}

public struct DayPlanSnapshot: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var weekdayMask: Int?
    public var blocks: [ScheduleBlockSnapshot]
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        weekdayMask: Int? = nil,
        blocks: [ScheduleBlockSnapshot] = [],
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.weekdayMask = weekdayMask
        self.blocks = blocks
        self.updatedAt = updatedAt
    }
}

public struct LiveScheduleState: Sendable {
    public var current: ScheduleBlockSnapshot?
    public var next: ScheduleBlockSnapshot?
    public var isGap: Bool
    public var periodStart: Date
    public var periodEnd: Date
    public var activeIndex: Int
    public var progress: Double
    public var statusTitle: String

    public init(
        current: ScheduleBlockSnapshot?,
        next: ScheduleBlockSnapshot?,
        isGap: Bool,
        periodStart: Date,
        periodEnd: Date,
        activeIndex: Int,
        progress: Double,
        statusTitle: String
    ) {
        self.current = current
        self.next = next
        self.isGap = isGap
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.activeIndex = activeIndex
        self.progress = progress
        self.statusTitle = statusTitle
    }
}

public enum ScheduleEngine {
    public static func sortedBlocks(_ blocks: [ScheduleBlockSnapshot]) -> [ScheduleBlockSnapshot] {
        blocks.sorted {
            ($0.startHour, $0.startMinute) < ($1.startHour, $1.startMinute)
        }
    }

    public static func validateNoOverlap(_ blocks: [ScheduleBlockSnapshot]) -> Bool {
        let sorted = sortedBlocks(blocks)
        guard sorted.count > 1 else { return true }
        for i in 0..<(sorted.count - 1) {
            let aEnd = sorted[i].endHour * 60 + sorted[i].endMinute
            let bStart = sorted[i + 1].startHour * 60 + sorted[i + 1].startMinute
            if aEnd > bStart { return false }
        }
        return true
    }

    public static func liveState(
        plan: DayPlanSnapshot,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> LiveScheduleState {
        let blocks = sortedBlocks(plan.blocks)
        guard !blocks.isEmpty else {
            return LiveScheduleState(
                current: nil,
                next: nil,
                isGap: true,
                periodStart: date,
                periodEnd: date,
                activeIndex: 0,
                progress: 0,
                statusTitle: "일정 없음"
            )
        }

        for (index, block) in blocks.enumerated() {
            let start = block.startDate(on: date, calendar: calendar)
            let end = block.endDate(on: date, calendar: calendar)
            if date >= start && date < end {
                let duration = end.timeIntervalSince(start)
                let progress = duration > 0 ? date.timeIntervalSince(start) / duration : 0
                let next = index + 1 < blocks.count ? blocks[index + 1] : nil
                return LiveScheduleState(
                    current: block,
                    next: next,
                    isGap: false,
                    periodStart: start,
                    periodEnd: end,
                    activeIndex: index,
                    progress: min(max(progress, 0), 1),
                    statusTitle: block.title
                )
            }
        }

        // Gap before first, between, or after last
        if let first = blocks.first {
            let firstStart = first.startDate(on: date, calendar: calendar)
            if date < firstStart {
                return LiveScheduleState(
                    current: nil,
                    next: first,
                    isGap: true,
                    periodStart: calendar.startOfDay(for: date),
                    periodEnd: firstStart,
                    activeIndex: 0,
                    progress: 0,
                    statusTitle: "휴식"
                )
            }
        }

        for i in 0..<(blocks.count - 1) {
            let end = blocks[i].endDate(on: date, calendar: calendar)
            let nextStart = blocks[i + 1].startDate(on: date, calendar: calendar)
            if date >= end && date < nextStart {
                return LiveScheduleState(
                    current: nil,
                    next: blocks[i + 1],
                    isGap: true,
                    periodStart: end,
                    periodEnd: nextStart,
                    activeIndex: i,
                    progress: 1,
                    statusTitle: "휴식"
                )
            }
        }

        let last = blocks[blocks.count - 1]
        let lastEnd = last.endDate(on: date, calendar: calendar)
        return LiveScheduleState(
            current: last,
            next: nil,
            isGap: true,
            periodStart: last.startDate(on: date, calendar: calendar),
            periodEnd: lastEnd,
            activeIndex: blocks.count - 1,
            progress: 1,
            statusTitle: "오늘 일정 끝"
        )
    }

    public static func contentState(
        from plan: DayPlanSnapshot,
        at date: Date = Date()
    ) -> ScheduleLiveContentState {
        let live = liveState(plan: plan, at: date)
        let colors = sortedBlocks(plan.blocks).map(\.colorToken)
        let currentTitle = live.isGap ? live.statusTitle : (live.current?.title ?? live.statusTitle)
        let currentStart: String = {
            if let c = live.current {
                return TimeFormatters.islandLabel(hour: c.startHour, minute: c.startMinute, on: date)
            }
            return TimeFormatters.islandTime.string(from: live.periodStart).replacingOccurrences(of: " ", with: "")
        }()
        let nextTitle = live.next?.title
        let nextStart: String? = live.next.map {
            TimeFormatters.islandLabel(hour: $0.startHour, minute: $0.startMinute, on: date)
        }

        return ScheduleLiveContentState(
            currentBlockId: live.current?.id,
            currentTitle: currentTitle,
            currentStartLabel: currentStart,
            nextTitle: nextTitle,
            nextStartLabel: nextStart,
            periodStart: live.periodStart,
            periodEnd: live.periodEnd,
            segmentColors: colors.isEmpty ? ["gold"] : colors,
            activeSegmentIndex: live.activeIndex,
            segmentProgress: live.progress
        )
    }
}
