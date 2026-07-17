import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var liveActivity: LiveActivityManager
    @State private var preMinutes = 5

    var body: some View {
        NavigationStack {
            Form {
                Section("동기화") {
                    LabeledContent("iCloud 컨테이너", value: AppGroupConstants.iCloudContainer)
                    Text("같은 Apple ID로 로그인한 Mac·iPhone에서 시간표가 SwiftData + CloudKit으로 동기화됩니다.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("알림") {
                    Stepper("사전 알림 \(preMinutes)분", value: $preMinutes, in: 0...30, step: 5)
                    Text("블록별 사전 알림은 편집 화면에서 조정할 수 있습니다. 기본 정시 알림은 항상 예약됩니다.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                #if os(iOS)
                Section("Live Activity") {
                    LabeledContent("Island 상태", value: liveActivity.isActive ? "표시 중" : "중지됨")
                    Text("Live Activity는 약 8시간 제한이 있습니다. 긴 하루는 중간에 다시 시작해 주세요.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                #else
                Section("iPhone") {
                    Text("Dynamic Island / 잠금 화면 Live Activity는 iPhone 앱에서만 표시됩니다. Mac에서는 시간표 편집·동기화에 집중합니다.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                #endif
                Section("정보") {
                    LabeledContent("앱", value: "Schedule Island")
                    LabeledContent("플랫폼", value: platformName)
                }
            }
            .navigationTitle("설정")
        }
    }

    private var platformName: String {
        #if os(iOS)
        "iOS"
        #elseif os(macOS)
        "macOS"
        #else
        "Unknown"
        #endif
    }
}
