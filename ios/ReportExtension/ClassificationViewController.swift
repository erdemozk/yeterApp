import IdentityLookup
import IdentityLookupUI
import UIKit

/// Yeter's screen in the iOS "Report Messages" flow. Pressing Done saves the
/// reported texts to the App Group as spam examples. The filter compares new
/// messages with them (`SpamEngine`), so close copies go to Junk from then on.
///
/// Nothing leaves the device: Info.plist deliberately has no network or SMS report
/// destination. That is why the answer to iOS is `.none` ("dismiss, take no other
/// action"); `.reportJunk` would generate a report with nowhere to go.
final class ClassificationViewController: ILClassificationUIExtensionViewController {

    /// Texts of the reported messages. Empty for calls and picture-only messages.
    private var texts: [String] = []

    /// The user's language list, not `Locale.current`: that one only reports
    /// languages the bundle is localized in, and this bundle has English alone.
    private let isTurkish = Locale.preferredLanguages.first?.hasPrefix("tr") ?? false

    // MARK: - ILClassificationUIExtensionViewController

    /// iOS calls this before the view is loaded.
    override func prepare(for request: ILClassificationRequest) {
        let messages = (request as? ILMessageClassificationRequest)?.messageCommunications ?? []
        texts = messages
            .compactMap { $0.messageBody?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        buildUI()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // iOS keeps Done disabled until this is true.
        extensionContext.isReadyForClassificationResponse = !texts.isEmpty
    }

    override func classificationResponse(for request: ILClassificationRequest) -> ILClassificationResponse {
        SharedStore.addSamples(texts.map { LabeledMessage(text: $0, label: .spam) })
        return ILClassificationResponse(action: .none)
    }

    // MARK: - UI

    private func buildUI() {
        view.backgroundColor = .systemBackground

        let stack = UIStackView(arrangedSubviews: texts.isEmpty ? emptyLabels() : messageLabels())
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])
    }

    private func messageLabels() -> [UILabel] {
        let preview = label(texts[0], font: .systemFont(ofSize: 14), color: .secondaryLabel)
        preview.numberOfLines = 4
        return [
            label(isTurkish ? "Yeter'e spam olarak öğret" : "Teach Yeter this is spam",
                  font: .systemFont(ofSize: 20, weight: .bold), color: .label),
            preview,
            label(isTurkish
                    ? "Yeter bu mesajı örnek olarak bu cihazda saklar ve bilinmeyen numaralardan gelen çok benzer mesajları Önemsiz'e taşır."
                    : "Yeter keeps this message on this device as an example and moves very similar messages from unknown senders to Junk.",
                  font: .systemFont(ofSize: 13), color: .secondaryLabel),
        ]
    }

    private func emptyLabels() -> [UILabel] {
        [
            label(isTurkish ? "Öğrenilecek metin yok" : "No text to learn from",
                  font: .systemFont(ofSize: 20, weight: .bold), color: .label),
            label(isTurkish
                    ? "Yeter yalnızca mesaj metinlerinden öğrenir. Aramalar ve metin içermeyen mesajlar kaydedilemez."
                    : "Yeter only learns from message text. Calls and messages without text cannot be saved.",
                  font: .systemFont(ofSize: 13), color: .secondaryLabel),
        ]
    }

    private func label(_ text: String, font: UIFont, color: UIColor) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = font
        label.textColor = color
        label.numberOfLines = 0
        label.textAlignment = .center
        return label
    }
}
