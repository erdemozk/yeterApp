import BackgroundTasks
import Foundation

/// Fetches the published word list from the project's public repository. The request
/// carries nothing about the user, and only the app makes it: the filter extension has
/// no network access.
enum WordListDownload {
    /// Installed versions keep asking for this address, so the file must not move.
    private static let published = URL(string: "https://raw.githubusercontent.com/erdemozk/yeterApp/main/wordlist.json")

    static let taskID = "com.ozkokdev.yeter.wordlist"
    static let interval: TimeInterval = 24 * 60 * 60

    /// The copy inside the app, for new installs and phones that are offline.
    static func bundled() -> PublishedWords {
        guard let url = Bundle.main.url(forResource: "wordlist", withExtension: "json"),
              let data = try? Data(contentsOf: url), let list = PublishedWords(json: data)
        else { fatalError("wordlist.json is missing from the app or broken") }
        return list
    }

    /// nil when the phone is offline, or the file is missing or broken.
    static func latest() async -> PublishedWords? {
        guard let url = address else { return nil }
        let configuration = URLSessionConfiguration.ephemeral // No cookies, nothing kept.
        configuration.timeoutIntervalForRequest = 15
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }
        guard let (data, response) = try? await session.data(from: url) else { return nil }
        if let http = response as? HTTPURLResponse, http.statusCode != 200 { return nil }
        return PublishedWords(json: data)
    }

    /// Asks iOS to wake the app for the next check. iOS decides when, and may wait long
    /// for an app that is rarely opened.
    static func scheduleRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: taskID)
        request.earliestBeginDate = Date(timeIntervalSinceNow: interval)
        try? BGTaskScheduler.shared.submit(request)
    }

    private static var address: URL? {
        #if DEBUG
        // UI tests give their own list, or an empty address to stay offline.
        if let test = ProcessInfo.processInfo.environment["WORDLIST_URL"] { return URL(string: test) }
        #endif
        return published
    }
}
