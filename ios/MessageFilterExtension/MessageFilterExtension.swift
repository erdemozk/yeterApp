import IdentityLookup
import NaturalLanguage

/// Entry point iOS calls for each SMS from an unknown sender. The decision itself
/// lives in `SpamEngine`, which the in-app tester shares. Everything runs on the
/// device; messages are never deferred to a server.
final class MessageFilterExtension: ILMessageFilterExtension {
    /// Loaded once per process: iOS reuses the process for several messages.
    private static let model = SpamModel.loadBundled()
}

extension MessageFilterExtension: ILMessageFilterQueryHandling, ILMessageFilterCapabilitiesQueryHandling {

    func handle(_ capabilitiesQueryRequest: ILMessageFilterCapabilitiesQueryRequest, context: ILMessageFilterExtensionContext, completion: @escaping (ILMessageFilterCapabilitiesQueryResponse) -> Void) {
        // Yeter only sorts into Junk, so it declares no sub-categories.
        completion(ILMessageFilterCapabilitiesQueryResponse())
    }

    func handle(_ queryRequest: ILMessageFilterQueryRequest, context: ILMessageFilterExtensionContext, completion: @escaping (ILMessageFilterQueryResponse) -> Void) {
        let response = ILMessageFilterQueryResponse()
        guard let body = queryRequest.messageBody else {
            response.action = .none
            completion(response)
            return
        }

        let verdict = SpamEngine.fromStore(model: Self.model).evaluate(body)
        response.action = verdict.isJunk ? .junk : .allow
        completion(response)

        // Counted after answering, so a slow keychain can never hold a message up.
        // iOS may suspend the process at any point from here on; the worst case is
        // one missed count. Kept on this thread because queued work would be even
        // less likely to run before a suspension.
        if let source = verdict.counterSource {
            BlockCounters.record(source)
        }
    }
}

private extension SpamVerdict {
    /// Which counter a junked message belongs to; nil when it was delivered.
    var counterSource: BlockCounters.Source? {
        switch reason {
        case .keyword: return .keyword
        case .model: return .model
        case .userSpam: return .sample
        case .allowWord, .userHam, .none: return nil
        }
    }
}
