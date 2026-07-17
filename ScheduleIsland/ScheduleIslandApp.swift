import SwiftUI
import SwiftData

@main
struct ScheduleIslandApp: App {
    @StateObject private var liveActivity = LiveActivityManager.shared
    private let container: ModelContainer

    init() {
        if let cloud = try? ModelContainerFactory.make() {
            container = cloud
        } else if let local = try? ModelContainerFactory.makeLocalFallback() {
            container = local
        } else {
            fatalError("Unable to create ModelContainer")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(liveActivity)
                .task {
                    SampleDataSeeder.seedIfNeeded(context: container.mainContext)
                }
        }
        .modelContainer(container)
        #if os(macOS)
        .defaultSize(width: 980, height: 680)
        #endif
    }
}

struct RootView: View {
    @AppStorage("didCompleteOnboarding") private var didCompleteOnboarding = false

    var body: some View {
        Group {
            if didCompleteOnboarding {
                MainTabView()
            } else {
                OnboardingView(didComplete: $didCompleteOnboarding)
            }
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("오늘", systemImage: "sun.max.fill") }
            ScheduleEditorView()
                .tabItem { Label("시간표", systemImage: "calendar") }
            SettingsView()
                .tabItem { Label("설정", systemImage: "gearshape") }
        }
    }
}
