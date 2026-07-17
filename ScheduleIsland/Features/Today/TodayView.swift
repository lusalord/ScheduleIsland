import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var liveActivity: LiveActivityManager
    @Query(sort: \DayPlanEntity.updatedAt, order: .reverse) private var plans: [DayPlanEntity]
    @State private var now = Date()

    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    private var plan: DayPlanEntity? { plans.first }
    private var snapshot: DayPlanSnapshot? { plan?.asSnapshot() }
    private var live: LiveScheduleState? {
        guard let snapshot else { return nil }
        return ScheduleEngine.liveState(plan: snapshot, at: now)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    if let snapshot, let live {
                        islandPreview(snapshot: snapshot, live: live)
                        timeline(snapshot: snapshot, live: live)
                    } else {
                        ContentUnavailableView("시간표 없음", systemImage: "calendar.badge.plus", description: Text("시간표 탭에서 추가하세요."))
                    }
                }
                .padding()
            }
            .background(Color(red: 0.96, green: 0.96, blue: 0.97).ignoresSafeArea())
            .navigationTitle("오늘")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    liveToggleButton
                }
            }
            .onReceive(timer) { now = $0 }
            .task {
                await refreshSideEffects()
            }
            .onChange(of: liveActivity.isActive) { _, _ in
                Task { await refreshSideEffects() }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Schedule Island")
                .font(.system(size: 28, weight: .bold, design: .rounded))
            Text(plan?.title ?? "동기화 대기")
                .foregroundStyle(.secondary)
            if let live {
                Text(live.isGap ? live.statusTitle : "지금 · \(live.current?.title ?? "")")
                    .font(.title3.weight(.semibold))
            }
        }
    }

    @ViewBuilder
    private func islandPreview(snapshot: DayPlanSnapshot, live: LiveScheduleState) -> some View {
        let state = ScheduleEngine.contentState(from: snapshot, at: now)
        VStack(spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("지금").font(.caption).foregroundStyle(.gray)
                    Text(state.currentTitle).font(.title2.bold()).foregroundStyle(.white)
                    Text(state.currentStartLabel).font(.subheadline.weight(.semibold)).foregroundStyle(Color(red: 0.95, green: 0.78, blue: 0.2))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("다음").font(.caption).foregroundStyle(.gray)
                    Text(state.nextTitle ?? "—").font(.title2.bold()).foregroundStyle(.white)
                    Text(state.nextStartLabel ?? "").font(.subheadline.weight(.semibold)).foregroundStyle(Color(red: 0.95, green: 0.78, blue: 0.2))
                }
            }
            SegmentProgressBar(
                colors: state.segmentColors,
                activeIndex: state.activeSegmentIndex,
                progress: state.segmentProgress
            )
            .frame(height: 14)
            Text(remainingText(live: live))
                .font(.subheadline)
                .foregroundStyle(.white)
        }
        .padding(18)
        .background(Color.black, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func timeline(snapshot: DayPlanSnapshot, live: LiveScheduleState) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(ScheduleEngine.sortedBlocks(snapshot.blocks)) { block in
                let isCurrent = live.current?.id == block.id && !live.isGap
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(BlockColorPalette.color(for: block.colorToken))
                        .frame(width: 6, height: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(block.title)
                            .font(isCurrent ? .headline.weight(.bold) : .headline)
                        Text("\(TimeFormatters.shortKorean.string(from: block.startDate(on: now))) – \(TimeFormatters.shortKorean.string(from: block.endDate(on: now)))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if isCurrent {
                        Text("진행 중")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color(red: 0.85, green: 0.55, blue: 0.1))
                    }
                }
                .padding(.vertical, 8)
                Divider()
            }
        }
        .padding(16)
        .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private var liveToggleButton: some View {
        #if os(iOS)
        Button(liveActivity.isActive ? "Island 중지" : "Island 시작") {
            Task {
                guard let snapshot else { return }
                if liveActivity.isActive {
                    await liveActivity.end()
                } else {
                    await liveActivity.start(plan: snapshot)
                }
            }
        }
        .disabled(snapshot == nil)
        #else
        Text("iPhone에서 Island")
            .foregroundStyle(.secondary)
        #endif
    }

    private func remainingText(live: LiveScheduleState) -> String {
        let mins = max(0, Int(live.periodEnd.timeIntervalSince(now) / 60))
        if live.statusTitle == "오늘 일정 끝" { return "오늘 일정 끝" }
        return "종료까지 \(mins)분 남음"
    }

    private func refreshSideEffects() async {
        guard let snapshot else { return }
        await NotificationScheduler.shared.reschedule(plan: snapshot)
        #if os(iOS)
        if liveActivity.isActive {
            await liveActivity.sync(plan: snapshot)
        }
        #endif
    }
}

struct SegmentProgressBar: View {
    let colors: [String]
    let activeIndex: Int
    let progress: Double

    var body: some View {
        GeometryReader { geo in
            let count = max(colors.count, 1)
            let spacing: CGFloat = 4
            let totalSpacing = spacing * CGFloat(count - 1)
            let width = (geo.size.width - totalSpacing) / CGFloat(count)
            ZStack(alignment: .leading) {
                HStack(spacing: spacing) {
                    ForEach(Array(colors.enumerated()), id: \.offset) { _, token in
                        Capsule()
                            .fill(BlockColorPalette.color(for: token))
                            .frame(width: width, height: geo.size.height)
                    }
                }
                let needleX = CGFloat(activeIndex) * (width + spacing) + width * CGFloat(min(max(progress, 0), 1))
                Capsule()
                    .fill(Color.white)
                    .frame(width: 3, height: geo.size.height + 6)
                    .offset(x: max(0, needleX - 1.5), y: -3)
            }
        }
    }
}
