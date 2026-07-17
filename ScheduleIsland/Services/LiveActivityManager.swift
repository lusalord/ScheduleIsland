import Foundation

#if os(iOS)
import ActivityKit
#endif

@MainActor
final class LiveActivityManager: ObservableObject {
    static let shared = LiveActivityManager()

    @Published private(set) var isActive = false

    #if os(iOS)
    private var activity: Activity<ScheduleActivityAttributes>?
    #endif

    func start(plan: DayPlanSnapshot) async {
        #if os(iOS)
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        await end()

        let attributes = ScheduleActivityAttributes(planTitle: plan.title, planId: plan.id)
        let state = ScheduleEngine.contentState(from: plan)
        let stale = ScheduleEngine.sortedBlocks(plan.blocks).last.map { $0.endDate(on: Date()) } ?? Date().addingTimeInterval(60 * 60 * 8)

        do {
            let activity = try Activity.request(
                attributes: attributes,
                content: .init(state: state, staleDate: stale),
                pushType: nil
            )
            self.activity = activity
            isActive = true
            persistSnapshot(plan)
        } catch {
            isActive = false
        }
        #else
        _ = plan
        isActive = false
        #endif
    }

    func sync(plan: DayPlanSnapshot) async {
        #if os(iOS)
        guard let activity else {
            if isActive { await start(plan: plan) }
            return
        }
        let state = ScheduleEngine.contentState(from: plan)
        let stale = ScheduleEngine.sortedBlocks(plan.blocks).last.map { $0.endDate(on: Date()) }
        await activity.update(.init(state: state, staleDate: stale))
        persistSnapshot(plan)
        #else
        _ = plan
        #endif
    }

    func end() async {
        #if os(iOS)
        for activity in Activity<ScheduleActivityAttributes>.activities {
            let finalState = activity.content.state
            await activity.end(
                .init(state: finalState, staleDate: nil),
                dismissalPolicy: .after(.now + 4)
            )
        }
        activity = nil
        isActive = false
        #else
        isActive = false
        #endif
    }

    private func persistSnapshot(_ plan: DayPlanSnapshot) {
        guard let defaults = UserDefaults(suiteName: AppGroupConstants.suiteName),
              let data = try? JSONEncoder().encode(plan) else { return }
        defaults.set(data, forKey: AppGroupConstants.liveSnapshotKey)
    }
}
