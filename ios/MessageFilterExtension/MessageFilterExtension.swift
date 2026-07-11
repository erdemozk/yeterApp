import IdentityLookup
import NaturalLanguage
import CoreML
import Foundation

final class MessageFilterExtension: ILMessageFilterExtension {
    // Load the CoreML model + NLModel ONCE per process. Previously this was rebuilt
    // on every single message inside offlineAction(for:), which was wasteful.
    fileprivate static let predictor: NLModel? = {
        guard let mlModel = try? YeterML(configuration: MLModelConfiguration()).model else { return nil }
        return try? NLModel(mlModel: mlModel)
    }()
}

extension MessageFilterExtension: ILMessageFilterQueryHandling, ILMessageFilterCapabilitiesQueryHandling {

    func handle(_ capabilitiesQueryRequest: ILMessageFilterCapabilitiesQueryRequest, context: ILMessageFilterExtensionContext, completion: @escaping (ILMessageFilterCapabilitiesQueryResponse) -> Void) {
        let response = ILMessageFilterCapabilitiesQueryResponse()
        completion(response)
    }

    func handle(_ queryRequest: ILMessageFilterQueryRequest, context: ILMessageFilterExtensionContext, completion: @escaping (ILMessageFilterQueryResponse) -> Void) {
        let (offlineAction, offlineSubAction) = self.offlineAction(for: queryRequest)

        switch offlineAction {
        case .allow, .junk, .promotion, .transaction:
            let response = ILMessageFilterQueryResponse()
            response.action = offlineAction
            response.subAction = offlineSubAction

            completion(response)

        case .none:
            context.deferQueryRequestToNetwork() { (networkResponse, error) in
                let response = ILMessageFilterQueryResponse()
                response.action = .none
                response.subAction = .none

                if let networkResponse = networkResponse {
                    (response.action, response.subAction) = self.networkAction(for: networkResponse)
                } else {
                    NSLog("Error deferring query request to network: \(String(describing: error))")
                }

                completion(response)
            }

        @unknown default:
            break
        }
    }

    private func offlineAction(for queryRequest: ILMessageFilterQueryRequest) -> (ILMessageFilterAction, ILMessageFilterSubAction) {
        guard let rawBody = queryRequest.messageBody else {
            return (.none, .none)
        }
        // Normalize once: lowercases AND neutralizes obfuscation (letter-spacing,
        // dotted letters, underscores, full-width chars) so "f r e e s p i n" == "freespin".
        // MUST stay identical to deobfuscate() in ml/train.swift — the model was trained on it.
        let body = MessageFilterExtension.deobfuscate(rawBody)
        let defaults = UserDefaults(suiteName: "group.com.ozkokdev.yeter.appgroup")

        // Allowlist wins over everything: if the user marked any of these words as
        // safe, never junk the message — even if a blocked word or the ML model matches.
        let allowWords = (defaults?.array(forKey: "allowWords") as? [String]) ?? []
        for word in allowWords {
            let needle = MessageFilterExtension.deobfuscate(word)
            if !needle.isEmpty && body.contains(needle) {
                return (.allow, .none)
            }
        }

        let words = (defaults?.array(forKey: "words") as? [String]) ?? []
        for word in words {
            let needle = MessageFilterExtension.deobfuscate(word)
            if !needle.isEmpty && body.contains(needle) {
                MessageFilterExtension.recordBlock(reason: "keyword", defaults: defaults)
                return (.junk, .none)
            }
        }

        if MessageFilterExtension.predictor?.predictedLabel(for: body) == "positive" {
            MessageFilterExtension.recordBlock(reason: "ml", defaults: defaults)
            return (.junk, .none)
        }

        return (.allow, .none)
    }

    // Bump the shared blocked-message counters so the app can show how much spam
    // Yeter has caught. Writes to the same App Group the blocklist lives in.
    // Aggregate integers only — no message content is ever persisted here.
    fileprivate static func recordBlock(reason: String, defaults: UserDefaults?) {
        guard let defaults = defaults else { return }
        defaults.set(defaults.integer(forKey: "blockedTotal") + 1, forKey: "blockedTotal")
        let reasonKey = reason == "keyword" ? "blockedByKeyword" : "blockedByML"
        defaults.set(defaults.integer(forKey: reasonKey) + 1, forKey: reasonKey)
    }

    // Shared text normalization — keep in lockstep with ml/train.swift's deobfuscate().
    fileprivate static func deobfuscate(_ input: String) -> String {
        var s = (input as NSString).precomposedStringWithCompatibilityMapping.lowercased()
        s = s.replacingOccurrences(of: "_", with: " ")
        if let re = try? NSRegularExpression(pattern: "(?:\\p{L}\\.){2,}\\p{L}\\.?") {
            let ns = s as NSString
            for m in re.matches(in: s, range: NSRange(location: 0, length: ns.length)).reversed() {
                let frag = ns.substring(with: m.range).replacingOccurrences(of: ".", with: "")
                s = (s as NSString).replacingCharacters(in: m.range, with: frag)
            }
        }
        let toks = s.split(whereSeparator: { $0 == " " || $0 == "\t" || $0 == "\n" }).map(String.init)
        var out: [String] = [], run: [String] = []
        func flush() { if run.count >= 3 { out.append(run.joined()) } else { out.append(contentsOf: run) }; run.removeAll() }
        for tk in toks { if tk.count == 1, let c = tk.first, c.isLetter { run.append(tk) } else { flush(); out.append(tk) } }
        flush()
        return out.joined(separator: " ")
    }

    private func networkAction(for networkResponse: ILNetworkResponse) -> (ILMessageFilterAction, ILMessageFilterSubAction) {
        return (.none, .none)
    }

}
