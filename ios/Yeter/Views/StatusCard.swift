import SwiftUI

/// Shows how much spam Yeter has caught, or how many words it blocks when that is
/// unknown. On a device iOS may drop the extension's writes (see BlockCounters), so a
/// total of 0 means "not known", never "nothing blocked", and is not shown as a number.
struct StatusCard: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        let counters = store.counters
        let isKnown = counters.total > 0

        VStack(spacing: 4) {
            Image(systemName: "checkmark.shield.fill")
                .font(.title)
                .foregroundStyle(.tint)
                .padding(12)
                .background(.tint.opacity(0.12), in: .circle)
            Text(isKnown ? counters.total : store.words[.block, default: []].count, format: .number)
                .font(.system(size: 44, weight: .heavy, design: .rounded))
                .foregroundStyle(.tint)
                .contentTransition(.numericText())
            Text(isKnown ? "stats.label" : "stats.wordsLabel").font(.headline)
            Text(isKnown ? "stats.subtitle" : "stats.wordsSubtitle")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            ViewThatFits {
                HStack { chips(counters, isKnown) }
                VStack { chips(counters, isKnown) }
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("statusCard")
    }

    @ViewBuilder
    private func chips(_ counters: BlockCounters, _ isKnown: Bool) -> some View {
        let taught = store.samples.filter { $0.label == .spam }.count
        if isKnown {
            chip("stats.byKeyword \(counters.byKeyword)", "text.magnifyingglass")
            chip("stats.byAI \(counters.byML)", "brain")
            if counters.bySample > 0 { chip("stats.bySample \(counters.bySample)", "doc.on.doc") }
        } else {
            chip("stats.aiFilter", "brain")
        }
        if taught > 0 { chip("stats.reported \(taught)", "hand.raised") }
    }

    private func chip(_ title: LocalizedStringKey, _ icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.fill.tertiary, in: .capsule)
    }
}
