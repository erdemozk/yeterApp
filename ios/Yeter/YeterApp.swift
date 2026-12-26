import SwiftUI

@main
struct YeterApp: App {
    @State private var store = AppStore()
    @AppStorage(Onboarding.shownKey) private var onboardingShown = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if onboardingShown {
                    HomeView()
                } else {
                    WelcomeView { onboardingShown = true }
                }
            }
            .environment(store)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                // The extensions may have written while the app was in the background.
                store.refresh()
                Task { await store.updateWordList() }
            case .background:
                if store.updatesWordList { WordListDownload.scheduleRefresh() }
            default:
                break
            }
        }
        .backgroundTask(.appRefresh(WordListDownload.taskID)) {
            guard await store.updatesWordList else { return }
            WordListDownload.scheduleRefresh()
            await store.updateWordList()
        }
    }
}
