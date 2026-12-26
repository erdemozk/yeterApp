import Foundation

enum Onboarding {
    static let shownKey = "onboardingShown"

    /// Versions up to 1.2 were written in React Native and kept this flag in AsyncStorage.
    /// Reads it once, so people who update do not see the introduction again.
    static func adoptReactNativeFlag(in defaults: UserDefaults = .standard) {
        guard defaults.object(forKey: shownKey) == nil else { return }
        defaults.set(reactNativeFlag(), forKey: shownKey)
    }

    private static func reactNativeFlag() -> Bool {
        guard let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first,
              let bundleID = Bundle.main.bundleIdentifier,
              let data = try? Data(contentsOf: support.appending(path: "\(bundleID)/RCTAsyncLocalStorage_V1/manifest.json")),
              let manifest = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return false }
        return manifest["@yeter_welcome_shown"] as? String == "true"
    }
}
