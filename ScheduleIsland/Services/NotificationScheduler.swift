import Foundation
import UserNotifications

@MainActor
final class NotificationScheduler {
    static let shared = NotificationScheduler()

    func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func reschedule(plan: DayPlanSnapshot, daysAhead: Int = 2) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let prefix = "schedule.\(plan.id.uuidString)"
        center.removePendingNotificationRequests(
            withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        )

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var requests: [UNNotificationRequest] = []

        for dayOffset in 0..<daysAhead {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: today) else { continue }
            for block in ScheduleEngine.sortedBlocks(plan.blocks) where block.notifyOnStart {
                if let req = makeRequest(
                    planId: plan.id,
                    block: block,
                    kind: "start",
                    fireDate: block.startDate(on: day),
                    title: "지금 시작",
                    body: "\(block.title) (\(TimeFormatters.shortKorean.string(from: block.startDate(on: day)))–\(TimeFormatters.shortKorean.string(from: block.endDate(on: day))))"
                ) {
                    requests.append(req)
                }
                if block.notifyMinutesBefore > 0 {
                    let fire = block.startDate(on: day).addingTimeInterval(TimeInterval(-block.notifyMinutesBefore * 60))
                    if fire > Date(),
                       let req = makeRequest(
                        planId: plan.id,
                        block: block,
                        kind: "pre\(block.notifyMinutesBefore)",
                        fireDate: fire,
                        title: "\(block.notifyMinutesBefore)분 후",
                        body: block.title
                       ) {
                        requests.append(req)
                    }
                }
            }
        }

        // Respect ~64 pending limit: keep soonest
        let trimmed = requests
            .sorted { ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() ?? .distantFuture
                < ($1.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() ?? .distantFuture }
            .prefix(50)

        for req in trimmed {
            try? await center.add(req)
        }
    }

    private func makeRequest(
        planId: UUID,
        block: ScheduleBlockSnapshot,
        kind: String,
        fireDate: Date,
        title: String,
        body: String
    ) -> UNNotificationRequest? {
        guard fireDate > Date() else { return nil }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.userInfo = ["planId": planId.uuidString, "blockId": block.id.uuidString]

        let comps = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let id = "schedule.\(planId.uuidString).\(block.id.uuidString).\(kind).\(comps.year ?? 0)\(comps.month ?? 0)\(comps.day ?? 0)"
        return UNNotificationRequest(identifier: id, content: content, trigger: trigger)
    }
}
