import ActivityKit
import SwiftUI
import WidgetKit

struct ScheduleLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ScheduleActivityAttributes.self) { context in
            LockScreenLiveActivityView(state: context.state, planTitle: context.attributes.planTitle)
                .activityBackgroundTint(.black.opacity(0.85))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("지금")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(context.state.currentTitle)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(context.state.currentStartLabel)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color(red: 0.95, green: 0.78, blue: 0.2))
                    }
                    .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("다음")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(context.state.nextTitle ?? "—")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(context.state.nextStartLabel ?? "")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color(red: 0.95, green: 0.78, blue: 0.2))
                    }
                    .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    IslandSegmentBar(
                        colors: context.state.segmentColors,
                        activeIndex: context.state.activeSegmentIndex,
                        progress: context.state.segmentProgress
                    )
                    .frame(height: 10)
                    .padding(.horizontal, 8)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 4) {
                        Text("종료까지")
                        Text(timerInterval: context.state.periodStart...context.state.periodEnd, countsDown: true)
                            .monospacedDigit()
                        Text("남음")
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 4)
                }
            } compactLeading: {
                Text(TimeFormatters.compactTitle(context.state.currentTitle))
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
            } compactTrailing: {
                Text(timerInterval: context.state.periodStart...context.state.periodEnd, countsDown: true)
                    .font(.caption2.monospacedDigit().weight(.semibold))
                    .foregroundStyle(Color(red: 0.95, green: 0.78, blue: 0.2))
                    .frame(width: 48)
                    .multilineTextAlignment(.trailing)
            } minimal: {
                let token = context.state.segmentColors.indices.contains(context.state.activeSegmentIndex)
                    ? context.state.segmentColors[context.state.activeSegmentIndex]
                    : "gold"
                Circle().fill(BlockColorPalette.color(for: token))
            }
        }
    }
}

struct LockScreenLiveActivityView: View {
    let state: ScheduleLiveContentState
    let planTitle: String

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("지금").font(.caption2).foregroundStyle(.secondary)
                    Text(state.currentTitle).font(.title3.bold()).foregroundStyle(.white)
                    Text(state.currentStartLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(red: 0.95, green: 0.78, blue: 0.2))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("다음").font(.caption2).foregroundStyle(.secondary)
                    Text(state.nextTitle ?? "—").font(.title3.bold()).foregroundStyle(.white)
                    Text(state.nextStartLabel ?? "")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(red: 0.95, green: 0.78, blue: 0.2))
                }
            }
            IslandSegmentBar(
                colors: state.segmentColors,
                activeIndex: state.activeSegmentIndex,
                progress: state.segmentProgress
            )
            .frame(height: 12)
            Text(timerInterval: state.periodStart...state.periodEnd, countsDown: true)
                .font(.subheadline)
                .foregroundStyle(.white)
            Text(planTitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(16)
    }
}
