import SwiftUI

/// The introduction, also shown from the menu as the setup guide.
struct WelcomeView: View {
    let onDone: () -> Void

    @Environment(\.openURL) private var openURL
    @State private var page = 0

    private var pages: [Page] { Page.setup }
    private var isLast: Bool { page == pages.count }

    var body: some View {
        VStack(spacing: 12) {
            TabView(selection: $page) {
                IntroPage().tag(0)
                ForEach(Array(pages.enumerated()), id: \.offset) { index, step in
                    StepPage(step: step).tag(index + 1)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            dots

            if isLast {
                Button(Page.filterIsInMessages ? "welcome.openMessages" : "welcome.goToSettings") {
                    openURL(Page.setupURL)
                }
                .buttonStyle(.bordered)
            }
            Button {
                if isLast { onDone() } else { withAnimation { page += 1 } }
            } label: {
                Text(isLast ? "welcome.getStarted" : "common.next").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("continue")
        }
        .controlSize(.large)
        .padding()
    }

    /// The system's page dots are white on white in light mode.
    private var dots: some View {
        HStack {
            ForEach(0...pages.count, id: \.self) { index in
                Capsule()
                    .fill(index == page ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                    .frame(width: index == page ? 20 : 8, height: 8)
            }
        }
        .animation(.snappy, value: page)
        .accessibilityHidden(true)
    }
}

struct Page {
    let title: LocalizedStringKey
    let text: LocalizedStringKey
    /// An SF Symbol, or a screenshot from the asset catalog.
    let picture: Picture

    enum Picture { case symbol(String), screenshot(String) }

    /// iOS 26 moved the filter setting from the Settings app into Messages.
    static var filterIsInMessages: Bool {
        if #available(iOS 26, *) { true } else { false }
    }

    static var setupURL: URL {
        URL(string: filterIsInMessages ? "sms:" : UIApplication.openSettingsURLString)!
    }

    static var setup: [Page] {
        filterIsInMessages ? [
            Page(title: "welcome.ios26Slide1Title", text: "welcome.ios26Slide1Desc", picture: .symbol("message.fill")),
            Page(title: "welcome.ios26Slide2Title", text: "welcome.ios26Slide2Desc", picture: .symbol("line.3.horizontal.decrease.circle.fill")),
            Page(title: "welcome.ios26Slide3Title", text: "welcome.ios26Slide3Desc", picture: .symbol("switch.2")),
        ] : [
            Page(title: "welcome.slide1Title", text: "welcome.slide1Desc", picture: .screenshot("Setup1")),
            Page(title: "welcome.slide2Title", text: "welcome.slide2Desc", picture: .screenshot("Setup2")),
            Page(title: "welcome.slide3Title", text: "welcome.slide3Desc", picture: .screenshot("Setup3")),
        ]
    }
}

private struct IntroPage: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                Image(.logo).resizable().scaledToFit().frame(maxWidth: 180)
                Text("welcome.welcomeTitle").font(.largeTitle.bold()).multilineTextAlignment(.center)
                VStack(alignment: .leading, spacing: 24) {
                    row("welcome.secSecure", "lock.shield")
                    row("welcome.secOpenSource", "chevron.left.forwardslash.chevron.right")
                    row("welcome.secCustomizable", "slider.horizontal.3")
                }
                .font(.headline)
            }
            .padding(.vertical, 40)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private func row(_ title: LocalizedStringKey, _ icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(.tint).frame(width: 32)
            Text(title)
        }
    }
}

private struct StepPage: View {
    let step: Page

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                switch step.picture {
                case .symbol(let name):
                    Image(systemName: name)
                        .font(.system(size: 80))
                        .foregroundStyle(.tint)
                        .frame(height: 200)
                        .accessibilityHidden(true)
                case .screenshot(let name):
                    Image(name)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 420)
                        .clipShape(.rect(cornerRadius: 24))
                        .accessibilityHidden(true)
                }
                Text(step.title).font(.title.bold())
                Text(step.text).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding(.vertical, 40)
            .padding(.horizontal)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}
