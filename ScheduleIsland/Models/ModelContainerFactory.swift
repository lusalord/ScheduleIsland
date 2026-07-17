import Foundation
import SwiftData

enum ModelContainerFactory {
    static func make() throws -> ModelContainer {
        let schema = Schema([DayPlanEntity.self, ScheduleBlockEntity.self])
        let config = ModelConfiguration(
            "ScheduleIsland",
            schema: schema,
            isStoredInMemoryOnly: false,
            groupContainer: .identifier(AppGroupConstants.suiteName),
            cloudKitDatabase: .private(AppGroupConstants.iCloudContainer)
        )
        return try ModelContainer(for: schema, configurations: [config])
    }

    /// Fallback when iCloud is unavailable (Simulator unsigned, no entitlement yet).
    static func makeLocalFallback() throws -> ModelContainer {
        let schema = Schema([DayPlanEntity.self, ScheduleBlockEntity.self])
        let config = ModelConfiguration(
            "ScheduleIslandLocal",
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [config])
    }
}

enum SampleDataSeeder {
    @MainActor
    static func seedIfNeeded(context: ModelContext) {
        let descriptor = FetchDescriptor<DayPlanEntity>()
        let existing = (try? context.fetch(descriptor)) ?? []
        guard existing.isEmpty else { return }

        let plan = DayPlanEntity(title: "평일 시간표")
        let sample: [(String, Int, Int, Int, Int, String)] = [
            ("미적 A", 10, 10, 11, 0, "crimson"),
            ("공업 일반 B", 11, 10, 12, 0, "gold"),
            ("영어", 13, 10, 14, 0, "olive"),
            ("수학", 14, 10, 15, 0, "sky"),
            ("체육", 15, 10, 16, 0, "indigo"),
            ("자율", 16, 10, 17, 0, "violet"),
            ("야자", 18, 0, 20, 0, "orange"),
            ("귀가", 20, 0, 20, 30, "teal")
        ]
        for item in sample {
            let block = ScheduleBlockEntity(
                title: item.0,
                startHour: item.1,
                startMinute: item.2,
                endHour: item.3,
                endMinute: item.4,
                colorToken: item.5
            )
            block.plan = plan
            plan.blocks.append(block)
        }
        context.insert(plan)
        try? context.save()
    }
}
