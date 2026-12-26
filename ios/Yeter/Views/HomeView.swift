import SwiftUI

struct HomeView: View {
    @Environment(AppStore.self) private var store
    @State private var kind = ListKind.block
    @State private var query = ""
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
            list
                .navigationTitle(editMode.isEditing ? "select.selected \(selection.count)" : "home.title")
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
        .alert("home.defaultsUpdated", isPresented: .init(get: { !store.retiredWords.isEmpty }, set: { if !$0 { store.retiredWords = [] } })) {
            Button("common.ok") {}
        } message: {
            Text("home.defaultsUpdatedDetail \(store.retiredWords.joined(separator: ", "))")
        }
        .sheet(isPresented: $isShowingGuide) {
            WelcomeView { isShowingGuide = false }
        }
    }

    private var list: some View {
        List(selection: $selection) {
            if !editMode.isEditing && query.isEmpty {
                Section { StatusCard() }.selectionDisabled()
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
        .searchable(text: $query, prompt: "home.search")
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
