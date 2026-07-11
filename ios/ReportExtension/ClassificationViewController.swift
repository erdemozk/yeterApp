import UIKit
import IdentityLookup
import IdentityLookupUI

// "Report Junk → Yeter" extension. When the user reports a message in Messages
// and routes it through Yeter, iOS presents this view controller and hands us
// the reported messages. We append their text to the shared App Group as new
// spam training examples (reportedSpam) so the model can be retrained on real
// field data (see ml/README.md feedback loop), then tell the system to report
// the message as junk.
//
// Privacy: the reported text only ever lands in Yeter's own App Group container
// on this device. Nothing is sent anywhere — there is no network/SMS report
// destination configured, so iOS handles the junk report through its standard path.
final class ClassificationViewController: ILClassificationUIExtensionViewController {

    private static let appGroup = "group.com.ozkokdev.yeter.appgroup"
    private var reportedMessages: [ILMessageCommunication] = []

    private let isTurkish: Bool = {
        if #available(iOS 16.0, *) {
            return Locale.current.language.languageCode?.identifier == "tr"
        }
        return Locale.current.languageCode == "tr"
    }()

    // MARK: - ILClassificationUIExtensionViewController

    override func prepare(for request: ILClassificationRequest) {
        if let messageRequest = request as? ILMessageClassificationRequest {
            reportedMessages = messageRequest.messageCommunications
        }
        buildUI()
    }

    override func classificationResponse(for request: ILClassificationRequest) -> ILClassificationResponse {
        persistReportedSpam(from: reportedMessages)
        return ILClassificationResponse(action: .reportJunk)
    }

    // MARK: - Persistence

    private func persistReportedSpam(from messages: [ILMessageCommunication]) {
        guard let defaults = UserDefaults(suiteName: Self.appGroup) else { return }

        var reported = defaults.array(forKey: "reportedSpam") as? [[String: String]] ?? []
        var existing = Set(reported.compactMap { $0["text"] })
        var added = 0

        for message in messages {
            guard let body = message.messageBody?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !body.isEmpty,
                  !existing.contains(body) else { continue }
            reported.append(["text": body, "label": "positive"])
            existing.insert(body)
            added += 1
        }

        guard added > 0 else { return }
        defaults.set(reported, forKey: "reportedSpam")
        defaults.set(defaults.integer(forKey: "reportedCount") + added, forKey: "reportedCount")
    }

    // MARK: - UI

    private func buildUI() {
        view.backgroundColor = .systemBackground

        let title = UILabel()
        title.text = isTurkish ? "Spam olarak bildiriliyor" : "Reporting as spam"
        title.font = .systemFont(ofSize: 20, weight: .bold)
        title.textColor = .label
        title.numberOfLines = 0
        title.textAlignment = .center

        let preview = UILabel()
        preview.text = reportedMessages.first?.messageBody
        preview.font = .systemFont(ofSize: 14)
        preview.textColor = .secondaryLabel
        preview.numberOfLines = 4
        preview.textAlignment = .center

        let note = UILabel()
        note.text = isTurkish
            ? "Yeter bunu öğrenecek ve benzer mesajları otomatik engelleyecek."
            : "Yeter will learn from this and block similar messages automatically."
        note.font = .systemFont(ofSize: 13)
        note.textColor = .tertiaryLabel
        note.numberOfLines = 0
        note.textAlignment = .center

        let stack = UIStackView(arrangedSubviews: [title, preview, note])
        stack.axis = .vertical
        stack.spacing = 12
        stack.alignment = .fill
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])
    }
}
