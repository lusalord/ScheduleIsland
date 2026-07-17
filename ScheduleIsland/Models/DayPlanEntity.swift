import Foundation
import SwiftData

@Model
final class DayPlanEntity {
    var id: UUID
    var title: String
    var weekdayMask: Int?
    var updatedAt: Date
    @Relationship(deleteRule: .cascade, inverse: \ScheduleBlockEntity.plan)
    var blocks: [ScheduleBlockEntity]

    init(
        id: UUID = UUID(),
        title: String,
        weekdayMask: Int? = nil,
        updatedAt: Date = Date(),
        blocks: [ScheduleBlockEntity] = []
    ) {
        self.id = id
        self.title = title
        self.weekdayMask = weekdayMask
        self.updatedAt = updatedAt
        self.blocks = blocks
    }

    func touch() {
        updatedAt = Date()
    }

    func asSnapshot() -> DayPlanSnapshot {
        DayPlanSnapshot(
            id: id,
            title: title,
            weekdayMask: weekdayMask,
            blocks: blocks.map { $0.asSnapshot() },
            updatedAt: updatedAt
        )
    }
}

@Model
final class ScheduleBlockEntity {
    var id: UUID
    var title: String
    var subtitle: String?
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var colorToken: String
    var notifyOnStart: Bool
    var notifyMinutesBefore: Int
    var plan: DayPlanEntity?

    init(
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

    func asSnapshot() -> ScheduleBlockSnapshot {
        ScheduleBlockSnapshot(
            id: id,
            title: title,
            subtitle: subtitle,
            startHour: startHour,
            startMinute: startMinute,
            endHour: endHour,
            endMinute: endMinute,
            colorToken: colorToken,
            notifyOnStart: notifyOnStart,
            notifyMinutesBefore: notifyMinutesBefore
        )
    }
}
