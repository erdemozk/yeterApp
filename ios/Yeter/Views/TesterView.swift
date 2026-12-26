import SwiftUI

/// Shows what the filter would do with a message, and lets the user correct it.
struct TesterView: View {
    @Environment(AppStore.self) private var store
    @State private var text = ""
    @State private var verdict: SpamVerdict?
    @State private var savedLabel: LabeledMessage.Label?
    @State private var isConfirmingClear = false
    @FocusState private var isTyping: Bool

    private var isBlank: Bool { text.allSatisfy(\.isWhitespace) }

    var body: some View {
        Form {
            Section {
                TextField("tester.placeholder", text: $text, axis: .vertical)
                    .lineLimit(4...10)
                    .focused($isTyping)
                    .accessibilityIdentifier("message")
                Button("tester.check") {
                    isTyping = false
                    Task { await check() }
                }
                .disabled(isBlank)
            } header: {
                Text("tester.intro").textCase(nil)
            }
            if let verdict { result(verdict) }
            samples
        }
        .navigationTitle("tester.title")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: text) {
            verdict = nil
            savedLabel = nil
        }
    }

    // MARK: - Result

    private func result(_ verdict: SpamVerdict) -> some View {
        Section {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verdict.isJunk ? "tester.junk" : "tester.allow").font(.headline)
                    Text(reason(verdict)).font(.subheadline).foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: verdict.isJunk ? "xmark.bin.fill" : "checkmark.circle.fill")
                    .foregroundStyle(verdict.isJunk ? .red : .green)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("verdict")

            LabeledContent("tester.teachTitle") {
                HStack {
                    Button("tester.markSpam") { teach(.spam) }.tint(.red)
                    Button("tester.markHam") { teach(.ham) }.tint(.green)
                }
                .buttonStyle(.bordered)
                .foregroundStyle(.primary)
            }
        } footer: {
            if savedLabel != nil { Text("tester.saved") }
        }
    }

    private func reason(_ verdict: SpamVerdict) -> LocalizedStringKey {
        let percent = verdict.score.map { Int(($0 * 100).rounded()) }
        return switch verdict.reason {
        case .allowWord: "tester.reasonAllowWord \(verdict.match ?? "")"
        case .userHam: "tester.reasonUserHam"
        case .keyword: "tester.reasonKeyword \(verdict.match ?? "")"
        case .userSpam: "tester.reasonUserSpam"
        case .model: "tester.reasonModel \(percent ?? 0)"
        case .none: percent.map { "tester.reasonNoneScore \($0)" } ?? "tester.reasonNone"
        }
    }

    private func check() async {
        let asked = text
        let answer = await store.check(asked)
        guard asked == text else { return } // edited in the meantime
        withAnimation { verdict = answer }
        AccessibilityNotification.Announcement(String(localized: answer.isJunk ? "tester.junk" : "tester.allow")).post()
    }

    private func teach(_ label: LabeledMessage.Label) {
        store.teach(text, label)
        savedLabel = label
        Task { await check() }
    }

    // MARK: - Taught messages

    private var samples: some View {
        Section {
            if store.samples.isEmpty {
                Text("tester.samplesEmpty").foregroundStyle(.secondary)
            } else {
                Text("tester.samples \(store.samples.count)")
                ShareLink("tester.share", item: SampleExport(messages: store.samples),
                          preview: SharePreview("tester.samplesTitle"))
                Button("tester.clear", systemImage: "trash", role: .destructive) { isConfirmingClear = true }
                    .confirmationDialog("tester.clearConfirm", isPresented: $isConfirmingClear, titleVisibility: .visible) {
                        Button("tester.clear", role: .destructive) { store.clearSamples() }
                    }
            }
        } header: {
            Text("tester.samplesTitle")
        } footer: {
            Text(store.samples.isEmpty ? "tester.privacy" : "tester.shareNote")
        }
    }
}

/// The taught messages as a JSON file in the format `ml/` reads.
struct SampleExport: Transferable {
    let messages: [LabeledMessage]

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { export in
            let rows = export.messages.map { ["text": $0.text, "label": $0.label.rawValue] }
            return try JSONSerialization.data(withJSONObject: rows, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        }
        .suggestedFileName("yeter-messages.json")
    }
}
