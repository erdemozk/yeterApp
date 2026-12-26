import SwiftUI

/// Shows how much spam Yeter has caught, or how many words it blocks when that is
/// unknown. On a device iOS may drop the extension's writes (see BlockCounters), so a
/// total of 0 means "not known", never "nothing blocked", and is not shown as a number.
///
/// Stays above the list. Collapsed, it folds into a slim bar with the same facts.
struct StatusCard: View {
    let isCollapsed: Bool

    @Environment(AppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var counters: BlockCounters { store.counters }
    private var isKnown: Bool { counters.total > 0 }
    private var number: Int { isKnown ? counters.total : store.words[.block, default: []].count }
    private var label: LocalizedStringResource { isKnown ? "stats.label" : "stats.wordsLabel" }
    private var subtitle: LocalizedStringResource { isKnown ? "stats.subtitle" : "stats.wordsSubtitle" }

    private struct Fact: Identifiable {
        let title: LocalizedStringResource
        let icon: String
        var id: String { icon }
    }

    private var facts: [Fact] {
        var facts: [Fact] = []
        if isKnown {
            facts.append(Fact(title: "stats.byKeyword \(counters.byKeyword)", icon: Icon.keyword))
            facts.append(Fact(title: "stats.byAI \(counters.byML)", icon: Icon.model))
            if counters.bySample > 0 { facts.append(Fact(title: "stats.bySample \(counters.bySample)", icon: Icon.sample)) }
        } else {
            facts.append(Fact(title: "stats.aiFilter", icon: Icon.model))
        }
        let taught = store.samples.filter { $0.label == .spam }.count
        if taught > 0 { facts.append(Fact(title: "stats.reported \(taught)", icon: "hand.raised")) }
        return facts
    }

    private var summary: String {
        let texts = [label, subtitle] + facts.map(\.title)
        return ([number.formatted()] + texts.map { String(localized: $0) }).joined(separator: ", ")
    }

    var body: some View {
        FoldingCard(progress: isCollapsed ? 1 : 0) { full } bar: { bar }
            .animation(reduceMotion ? nil : .timingCurve(0.25, 0.1, 0.25, 1, duration: 0.28), value: isCollapsed)
            // It stays on screen, so it must leave room for the list at the largest text sizes.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            // One element on top that says the same in both states. Not the card itself: its
            // faded-out content would keep the element at the expanded size, over the list.
            .accessibilityHidden(true)
            .overlay {
                Color.clear
                    .accessibilityElement()
                    .accessibilityLabel(summary)
                    .accessibilityIdentifier("statusCard")
            }
    }

    // MARK: - Expanded

    private var full: some View {
        VStack(spacing: 4) {
            Image(systemName: "checkmark.shield.fill")
                .font(.title)
                .foregroundStyle(.tint)
                .padding(12)
                .background(.tint.opacity(0.12), in: .circle)
            Text(number, format: .number)
                .font(.system(size: 44, weight: .heavy, design: .rounded))
                .foregroundStyle(.tint)
                .contentTransition(.numericText())
            Text(label).font(.headline)
            Text(subtitle)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            ViewThatFits {
                HStack { chips }
                VStack { chips }
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
    }

    private var chips: some View {
        ForEach(facts) { fact in
            Label { Text(fact.title) } icon: { Image(systemName: fact.icon) }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.fill.tertiary, in: .capsule)
        }
    }

    // MARK: - Collapsed

    private var bar: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) {
                barSummary(labelFont: .subheadline)
                barStats
            }
            HStack(spacing: 8) {
                barSummary(labelFont: .footnote)
                barStats
            }
            // Large numbers or text: the label matters more than the details.
            barSummary(labelFont: .subheadline)
        }
        .lineLimit(1)
        .padding(.horizontal, 16)
    }

    private func barSummary(labelFont: Font) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark.shield.fill")
                .font(.footnote)
                .foregroundStyle(.tint)
                .frame(width: 28, height: 28)
                .background(.tint.opacity(0.12), in: .circle)
                .padding(.trailing, 4)
            Text(number, format: .number)
                .font(.system(.title3, design: .rounded, weight: .heavy))
                .foregroundStyle(.tint)
            Text(label).font(labelFont.bold())
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var barStats: some View {
        if isKnown {
            stat(Text(counters.byKeyword, format: .number), Icon.keyword)
            stat(Text(counters.byML, format: .number), Icon.model)
            if counters.bySample > 0 { stat(Text(counters.bySample, format: .number), Icon.sample) }
        } else {
            stat(Text("stats.aiFilter"), Icon.model)
        }
    }

    private func stat(_ value: Text, _ icon: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).foregroundStyle(.tint)
            value.foregroundStyle(.secondary)
        }
        .font(.footnote.bold())
    }

    private enum Icon {
        static let keyword = "text.magnifyingglass"
        static let model = "brain"
        static let sample = "doc.on.doc"
    }
}

/// Folds `full` into `bar` as `progress` goes from 0 to 1. The full content fades and
/// lifts away in the first half and the bar fades in over the second, so that the two
/// never show through each other.
private struct FoldingCard<Full: View, Bar: View>: View, Animatable {
    var progress: Double
    @ViewBuilder let full: Full
    @ViewBuilder let bar: Bar

    @State private var fullHeight: CGFloat?
    @ScaledMetric private var barHeight: CGFloat = 60

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        full
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { fullHeight = $0 }
            .scaleEffect(1 - 0.06 * progress)
            .offset(y: -14 * progress)
            .opacity(1 - min(progress / 0.55, 1))
            .frame(height: fullHeight.map { $0 + (barHeight - $0) * progress }, alignment: .top)
            .frame(maxWidth: .infinity)
            .overlay { bar.opacity(max((progress - 0.45) / 0.55, 0)) }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 24))
            .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(.tint.opacity(0.15)) }
            .shadow(color: .accentColor.opacity(0.1), radius: 14, y: 6)
    }
}
