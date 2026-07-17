import SwiftUI
import SwiftData

struct ScheduleEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DayPlanEntity.updatedAt, order: .reverse) private var plans: [DayPlanEntity]
    @State private var editingBlock: ScheduleBlockEntity?
    @State private var showAdd = false

    private var plan: DayPlanEntity? { plans.first }

    var body: some View {
        NavigationStack {
            List {
                if let plan {
                    Section(plan.title) {
                        ForEach(sortedBlocks(plan)) { block in
                            Button {
                                editingBlock = block
                            } label: {
                                HStack {
                                    Circle()
                                        .fill(BlockColorPalette.color(for: block.colorToken))
                                        .frame(width: 10, height: 10)
                                    VStack(alignment: .leading) {
                                        Text(block.title).foregroundStyle(.primary)
                                        Text(timeRange(block))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                        .onDelete { indexSet in
                            delete(at: indexSet, in: plan)
                        }
                    }
                    Section {
                        Text("Mac과 iPhone은 SwiftData + CloudKit으로 자동 동기화됩니다.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    ContentUnavailableView("시간표 없음", systemImage: "plus.circle", description: Text("새 시간표를 만드세요."))
                }
            }
            .navigationTitle("시간표")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        ensurePlan()
                        showAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                if let plan {
                    BlockEditorSheet(plan: plan, block: nil)
                }
            }
            .sheet(item: $editingBlock) { block in
                if let plan {
                    BlockEditorSheet(plan: plan, block: block)
                }
            }
        }
    }

    private func sortedBlocks(_ plan: DayPlanEntity) -> [ScheduleBlockEntity] {
        plan.blocks.sorted { ($0.startHour, $0.startMinute) < ($1.startHour, $1.startMinute) }
    }

    private func timeRange(_ block: ScheduleBlockEntity) -> String {
        String(format: "%02d:%02d – %02d:%02d", block.startHour, block.startMinute, block.endHour, block.endMinute)
    }

    private func ensurePlan() {
        guard plans.isEmpty else { return }
        let plan = DayPlanEntity(title: "내 시간표")
        modelContext.insert(plan)
        try? modelContext.save()
    }

    private func delete(at offsets: IndexSet, in plan: DayPlanEntity) {
        let blocks = sortedBlocks(plan)
        for index in offsets {
            modelContext.delete(blocks[index])
        }
        plan.touch()
        try? modelContext.save()
        Task {
            await NotificationScheduler.shared.reschedule(plan: plan.asSnapshot())
            #if os(iOS)
            await LiveActivityManager.shared.sync(plan: plan.asSnapshot())
            #endif
        }
    }
}

struct BlockEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let plan: DayPlanEntity
    let block: ScheduleBlockEntity?

    @State private var title: String = ""
    @State private var start = Date()
    @State private var end = Date()
    @State private var colorToken = "gold"
    @State private var notifyOnStart = true
    @State private var overlapError = false

    var body: some View {
        NavigationStack {
            Form {
                TextField("과목명", text: $title)
                DatePicker("시작", selection: $start, displayedComponents: .hourAndMinute)
                DatePicker("종료", selection: $end, displayedComponents: .hourAndMinute)
                Picker("색", selection: $colorToken) {
                    ForEach(BlockColorPalette.tokens, id: \.self) { token in
                        HStack {
                            Circle().fill(BlockColorPalette.color(for: token)).frame(width: 12, height: 12)
                            Text(token)
                        }.tag(token)
                    }
                }
                Toggle("시작 시 알림", isOn: $notifyOnStart)
                if overlapError {
                    Text("다른 블록과 시간이 겹칩니다.")
                        .foregroundStyle(.red)
                }
            }
            .navigationTitle(block == nil ? "블록 추가" : "블록 편집")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear { load() }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 360)
        #endif
    }

    private func load() {
        let cal = Calendar.current
        if let block {
            title = block.title
            colorToken = block.colorToken
            notifyOnStart = block.notifyOnStart
            start = cal.date(bySettingHour: block.startHour, minute: block.startMinute, second: 0, of: Date()) ?? Date()
            end = cal.date(bySettingHour: block.endHour, minute: block.endMinute, second: 0, of: Date()) ?? Date()
        } else {
            let hour = cal.component(.hour, from: Date())
            start = cal.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
            end = cal.date(bySettingHour: hour + 1, minute: 0, second: 0, of: Date()) ?? Date()
            colorToken = BlockColorPalette.token(at: plan.blocks.count)
        }
    }

    private func save() {
        let cal = Calendar.current
        let sh = cal.component(.hour, from: start)
        let sm = cal.component(.minute, from: start)
        let eh = cal.component(.hour, from: end)
        let em = cal.component(.minute, from: end)

        let candidate = ScheduleBlockSnapshot(
            id: block?.id ?? UUID(),
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            startHour: sh,
            startMinute: sm,
            endHour: eh,
            endMinute: em,
            colorToken: colorToken,
            notifyOnStart: notifyOnStart
        )
        var others = plan.blocks.filter { $0.id != candidate.id }.map { $0.asSnapshot() }
        others.append(candidate)
        guard ScheduleEngine.validateNoOverlap(others) else {
            overlapError = true
            return
        }

        if let block {
            block.title = candidate.title
            block.startHour = sh
            block.startMinute = sm
            block.endHour = eh
            block.endMinute = em
            block.colorToken = colorToken
            block.notifyOnStart = notifyOnStart
        } else {
            let entity = ScheduleBlockEntity(
                id: candidate.id,
                title: candidate.title,
                startHour: sh,
                startMinute: sm,
                endHour: eh,
                endMinute: em,
                colorToken: colorToken,
                notifyOnStart: notifyOnStart
            )
            entity.plan = plan
            plan.blocks.append(entity)
            modelContext.insert(entity)
        }
        plan.touch()
        try? modelContext.save()
        Task {
            await NotificationScheduler.shared.reschedule(plan: plan.asSnapshot())
            #if os(iOS)
            await LiveActivityManager.shared.sync(plan: plan.asSnapshot())
            #endif
        }
        dismiss()
    }
}
