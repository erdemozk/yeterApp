import SwiftUI

/// The two Settings pages where the filter is turned on, drawn after iOS 27.
/// Drawn instead of photographed so that they match the phone's language and appearance.
struct SetupPicture: View {
    enum Screen { case messages, textFilter }

    let screen: Screen

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(screen == .messages ? "setup.messages" : "setup.textFilter")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .overlay(alignment: .leading) {
                    Image(systemName: "chevron.left")
                        .fontWeight(.semibold)
                        .frame(width: 40, height: 40)
                        .background(card, in: .circle)
                }
                .padding(.bottom, 24)

            switch screen {
            case .messages: messages
            case .textFilter: textFilter
            }
        }
        .padding(20)
        .background(Color(.systemGroupedBackground), in: .rect(cornerRadius: 36))
        .overlay { RoundedRectangle(cornerRadius: 36).strokeBorder(.separator) }
        .frame(maxWidth: 340)
        // A picture: it does not grow with the text size, react to touch or get read out.
        .dynamicTypeSize(.large)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var card: Color { Color(.secondarySystemGroupedBackground) }

    @ViewBuilder
    private var messages: some View {
        Text("setup.unknownSenders")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.leading, 16)
            .padding(.bottom, 8)
        VStack(spacing: 0) {
            row("setup.screenUnknown") { toggle }
            Divider().padding(.horizontal, 16)
            row("setup.allowNotifications") { chevron }
            Divider().padding(.horizontal, 16)
            row("setup.textFilter") {
                Text("setup.none").foregroundStyle(.secondary)
                chevron
            }
            .overlay { highlight }
            Divider().padding(.horizontal, 16)
            row("setup.filterSpam") { toggle }
        }
        .background(card, in: .rect(cornerRadius: 24))
    }

    private var textFilter: some View {
        VStack(spacing: 0) {
            row("setup.none", icon: { Color.clear }) {}
            Divider().padding(.leading, 56).padding(.trailing, 16)
            row("home.title", icon: { Image(.logo).resizable().scaledToFit() }) {
                Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(.tint)
            }
            .overlay { highlight }
        }
        .background(card, in: .rect(cornerRadius: 24))
    }

    // MARK: - Parts

    private func row(_ title: LocalizedStringKey, @ViewBuilder trailing: () -> some View) -> some View {
        HStack(spacing: 8) {
            Text(title).multilineTextAlignment(.leading).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 52)
    }

    private func row(_ title: LocalizedStringKey, icon: () -> some View, @ViewBuilder trailing: () -> some View) -> some View {
        HStack(spacing: 0) {
            icon().frame(width: 28, height: 28).padding(.leading, 16)
            row(title, trailing: trailing).padding(.leading, -4)
        }
    }

    private var toggle: some View {
        Toggle("", isOn: .constant(true)).labelsHidden().tint(.green)
    }

    private var chevron: some View {
        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
    }

    private var highlight: some View {
        RoundedRectangle(cornerRadius: 16).strokeBorder(.red, lineWidth: 2.5).padding(.horizontal, 4)
    }
}

#Preview("Messages") { SetupPicture(screen: .messages) }
#Preview("Text Message Filter") { SetupPicture(screen: .textFilter) }
