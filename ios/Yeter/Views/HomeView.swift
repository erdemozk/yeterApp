import SwiftUI

struct HomeView: View {
    @Environment(AppStore.self) private var store
    @State private var kind = ListKind.block
    @State private var query = ""
    @State private var isSearching = false
    @State private var isScrolled = false
    @State private var editMode = EditMode.inactive
    @State private var selection = Set<String>()
    @State private var typedWord = ""
    @State private var isAdding = false
    @State private var isConfirmingDelete = false
    @State private var isConfirmingReset = false
    @State private var isShowingGuide = false
    @State private var notice: LocalizedStringKey?

    private var words: [String] { store.words[kind, default: []] }

    private var visibleWords: [String] {
        let key = WordList.searchKey(query.trimmingCharacters(in: .whitespaces))
        return key.isEmpty ? words : words.filter { WordList.searchKey($0).contains(key) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if ScrolledDown.isSupported {
                    statusCard(isCollapsed: isScrolled || isSearching || editMode.isEditing)
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                }
                list
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(editMode.isEditing ? "select.selected \(selection.count)" : "home.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .alert(kind == .block ? "home.addWordTitle" : "home.addAllowWordTitle", isPresented: $isAdding) {
                TextField("home.addPlaceholder", text: $typedWord)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("common.cancel", role: .cancel) {}
                Button("home.addButton", action: add)
            }
        }
        .alert(notice ?? "", isPresented: .init(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("common.ok") {}
        }
        .alert("home.listUpdated", isPresented: .init(get: { !store.listNews.isEmpty }, set: { if !$0 { store.dismissListNews() } })) {
            Button("common.ok") {}
        } message: {
            Text(listNewsText)
        }
        .sheet(isPresented: $isShowingGuide) {
            WelcomeView { isShowingGuide = false }
        }
    }

    private var listNewsText: String {
        let news = store.listNews
        let names = { (words: [String]) in words.prefix(12).joined(separator: ", ") + (words.count > 12 ? "…" : "") }
        var lines: [String] = []
        if !news.added.isEmpty { lines.append(String(localized: "home.listAdded \(names(news.added))")) }
        if !news.removed.isEmpty { lines.append(String(localized: "home.listRemoved \(names(news.removed))")) }
        return lines.joined(separator: "\n\n")
    }

    private func statusCard(isCollapsed: Bool) -> some View {
        StatusCard(isCollapsed: isCollapsed)
            .onLongPressGesture { isConfirmingReset = store.counters.total > 0 }
    }

    private var list: some View {
        List(selection: $selection) {
            if !editMode.isEditing && query.isEmpty {
                if !ScrolledDown.isSupported {
                    Section { statusCard(isCollapsed: false) }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .selectionDisabled()
                }
                Section {
                    NavigationLink { TesterView() } label: {
                        Label("home.testMessage", systemImage: "text.bubble")
                    }
                }
                .selectionDisabled()
            }
            Section {
                ForEach(visibleWords, id: \.self) { word in
                    Text(word)
                        // Not onDelete: in edit mode that replaces the selection circles.
                        .swipeActions {
                            Button("common.delete", systemImage: "trash", role: .destructive) {
                                store.remove([word], from: kind)
                            }
                        }
                }
                if words.isEmpty {
                    Text(kind == .block ? "home.blocklistEmpty" : "home.allowlistEmpty")
                        .foregroundStyle(.secondary)
                        .selectionDisabled()
                }
            } header: {
                Picker("", selection: $kind) {
                    Text("home.blocklistTab").tag(ListKind.block)
                    Text("home.allowlistTab").tag(ListKind.allow)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .textCase(nil)
                .padding(.bottom, 8)
            }
        }
        .environment(\.editMode, $editMode)
        .modifier(ScrolledDown(isScrolled: $isScrolled))
        .searchable(text: $query, isPresented: $isSearching, prompt: "home.search")
        .overlay {
            if !words.isEmpty && visibleWords.isEmpty { ContentUnavailableView.search(text: query) }
        }
        .onChange(of: kind) { stopEditing() }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        if editMode.isEditing {
            ToolbarItem(placement: .topBarLeading) {
                let allSelected = !visibleWords.isEmpty && selection.isSuperset(of: visibleWords)
                Button(allSelected ? "select.none" : "select.all") {
                    selection = allSelected ? [] : Set(visibleWords)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("common.done") { stopEditing() }.fontWeight(.semibold)
            }
            ToolbarItemGroup(placement: .bottomBar) {
                Spacer()
                Button("common.delete", role: .destructive) { isConfirmingDelete = true }
                    .disabled(selection.isEmpty)
                    .confirmationDialog("select.deleteSelectedConfirm", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
                        Button("common.delete", role: .destructive) {
                            store.remove(selection, from: kind)
                            stopEditing()
                        }
                    }
            }
        } else {
            ToolbarItem(placement: .topBarTrailing) {
                Menu("home.more", systemImage: "ellipsis") {
                    Button("common.select", systemImage: "checkmark.circle") { withAnimation { editMode = .active } }
                        .disabled(words.isEmpty)
                    Button("home.setupGuide", systemImage: "questionmark.circle") { isShowingGuide = true }
                    Toggle(isOn: .init(get: { store.updatesWordList }, set: { isOn in
                        store.updatesWordList = isOn
                        if isOn { Task { await store.updateWordList(now: true) } }
                    })) {
                        Text("home.updateList")
                        Text("home.updateListDetail")
                    }
                    if store.counters.total > 0 {
                        Button("stats.reset", systemImage: "arrow.counterclockwise", role: .destructive) { isConfirmingReset = true }
                    }
                }
                .confirmationDialog("stats.resetConfirm", isPresented: $isConfirmingReset, titleVisibility: .visible) {
                    Button("common.reset", role: .destructive) { store.resetCounters() }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("home.addButton", systemImage: "plus") {
                    typedWord = ""
                    isAdding = true
                }
            }
        }
    }

    private func add() {
        let result = withAnimation { store.add(typedWord, to: kind) }
        switch result {
        case .added:
            query = "" // so that a search does not hide the new word
        case .exists(let word):
            notice = "home.wordExists \(word)"
        case .tooShort:
            notice = "home.wordTooShort"
        }
    }

    private func stopEditing() {
        withAnimation { editMode = .inactive }
        selection = []
    }
}

/// Reports whether a list is scrolled away from its top. The two thresholds are apart so
/// that the header, which follows this value, cannot flicker between its states.
private struct ScrolledDown: ViewModifier {
    @Binding var isScrolled: Bool

    /// iOS 17 cannot report the scroll position. There the card scrolls away with the list.
    static var isSupported: Bool {
        if #available(iOS 18, *) { true } else { false }
    }

    private struct Position: Equatable {
        let offset: CGFloat
        /// How far the list can scroll.
        let range: CGFloat
    }

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.onScrollGeometryChange(for: Position.self) { geometry in
                let insets = geometry.contentInsets
                return Position(offset: geometry.contentOffset.y + insets.top,
                                range: geometry.contentSize.height + insets.top + insets.bottom - geometry.containerSize.height)
            } action: { _, position in
                if position.offset < 8 {
                    isScrolled = false
                } else if position.offset > 40, position.range > Self.roomNeeded {
                    isScrolled = true
                }
            }
        } else {
            content
        }
    }

    /// Collapsing makes the list taller by about 130 points, 180 with large text. A list that then no longer
    /// scrolls would jump back to its top and open the header again.
    private static let roomNeeded: CGFloat = 220
}
