#if DEBUG
import Foundation

/// Lets the UI tests start from a known state. Not part of release builds.
enum UITestSupport {
    static func resetIfAsked() {
        guard ProcessInfo.processInfo.arguments.contains("--reset-store"), let defaults = SharedStore.defaults else { return }
        for key in [SharedStore.Key.words, SharedStore.Key.allowWords, SharedStore.Key.defaultsVersion, SharedStore.Key.samples] {
            defaults.removeObject(forKey: key)
        }
        BlockCounters.reset()
        UserDefaults.standard.set(false, forKey: Onboarding.shownKey)
    }
}
#endif
