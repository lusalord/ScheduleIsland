import SwiftUI

struct OnboardingView: View {
    @Binding var didComplete: Bool
    @State private var step = 0

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            Text("Schedule Island")
                .font(.system(size: 36, weight: .bold, design: .rounded))
            Text(stepCopy)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)

            Spacer()
            Button(step == 2 ? "시작하기" : "다음") {
                Task { await advance() }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.bottom, 40)
        }
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var stepCopy: String {
        switch step {
        case 0: return "시간 시작에 알려면 알림 권한이 필요합니다."
        case 1: return "샘플 평일 시간표가 준비되어 있습니다. Mac과 iPhone은 iCloud로 동기화됩니다."
        default:
            #if os(iOS)
            return "오늘 화면에서 Island를 켜면 Dynamic Island·잠금 화면에 지금/다음 교시가 표시됩니다."
            #else
            return "Mac에서 시간표를 편집하면 iPhone Live Activity에도 반영됩니다."
            #endif
        }
    }

    private func advance() async {
        if step == 0 {
            _ = await NotificationScheduler.shared.requestAuthorization()
        }
        if step >= 2 {
            didComplete = true
        } else {
            step += 1
        }
    }
}
