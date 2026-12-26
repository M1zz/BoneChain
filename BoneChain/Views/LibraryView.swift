import SwiftUI
import PhotosUI

/// Search across every chain and card, a page at a time.
struct LibraryView: View {
    enum Filter: String, CaseIterable, Identifiable {
        case all, weak, unseen, mine

        var id: String { rawValue }

        var title: LocalizedStringKey {
            switch self {
            case .all: return "모두"
            case .weak: return "틀린 칸이 있는 것"
            case .unseen: return "아직 안 본 것"
            case .mine: return "내가 만든 것"
            }
        }
    }

    @Environment(Store.self) private var store
    @State private var query = ""
    @State private var filter: Filter = .all

    private var results: [StudyItem] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.activeItems.filter { item in
            guard needle.isEmpty || item.searchText.contains(needle) else { return false }
            switch filter {
            case .all: return true
            case .weak: return store.hasMissedSlots(item)
            case .unseen: return !store.isStarted(item)
            case .mine: return item.isMine
            }
        }
    }

    var body: some View {
        let items = results

        VStack(spacing: 10) {
            TextField("횡격막, diaphragm, 칼륨", text: $query)
                .font(.body)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .background(Theme.soft, in: RoundedRectangle(cornerRadius: 14))
            if items.isEmpty {
                if filter == .mine && query.isEmpty {
                    ContentUnavailableView(
                        "아직 만든 사슬이 없습니다",
                        systemImage: "link",
                        description: Text("교재에서 본 내용을 사슬로 만들어 보세요.")
                    )
                } else {
                    ContentUnavailableView(
                        "맞는 항목이 없습니다",
                        systemImage: "magnifyingglass",
                        description: Text("다른 낱말이나 상태로 찾아보세요.")
                    )
                }
            } else {
                PagedRows(items: items, rowHeight: 92) { item in
                    NavigationLink(value: item.id) {
                        ItemRow(item: item)
                            .padding(.horizontal, 14)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Theme.soft, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
                // A new search starts from its first page.
                .id(query + filter.rawValue)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .background(Theme.background)
        .navigationTitle("찾아보기")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("상태", selection: $filter) {
                        ForEach(Filter.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                } label: {
                    Label("상태", systemImage: filter == .all ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                }
            }
        }
    }
}

/// The full content of one chain or card, for reading rather than recalling.
struct ItemDetailView: View {
    private enum Page: Hashable {
        case content, relations, roots, picture
    }

    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    let itemID: String
    /// Opens another item from the relation map.
    let open: (String) -> Void
    #if DEBUG
    // `-demoPicture YES` opens the picture page, for screenshots.
    @State private var page = UserDefaults.standard.bool(forKey: "demoPicture") ? Page.picture : .content
    #else
    @State private var page = Page.content
    #endif
    /// Opens on the organ, the picture the learner tapped to get here. The bone is one tap away.
    @State private var focus = 2
    @State private var picked: PhotosPickerItem?

    var body: some View {
        if let item = store.item(id: itemID) {
            let links = store.rootLinks(for: item)
            let relations = store.relations(for: item)
            let hasPicture = store.hasPicture(item)
            let hasOwnPicture = store.pictured.contains(item.id)
            let shown: Page = (page == .roots && links.isEmpty) || (page == .relations && relations.isEmpty) || (page == .picture && !hasPicture) ? .content : page

            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(item.kind == .chain ? item.groupTitle : String(localized: "\(item.groupTitle) 카드"))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Theme.dim)
                    ItemTitle(item: item, showsPlace: store.scenes[item.id] == nil)
                    HStack(spacing: 10) {
                        BoxDots(box: store.review(for: item)?.box ?? 0)
                        Text(status(of: item))
                            .font(.body)
                            .foregroundStyle(Theme.dim)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                if !links.isEmpty || !relations.isEmpty || hasPicture {
                    Switcher(options: pages(for: item, hasRelations: !relations.isEmpty, hasRoots: !links.isEmpty, hasPicture: hasPicture),
                             selection: Binding(get: { shown }, set: { page = $0 }))
                }
                Group {
                    switch shown {
                    case .content:
                        if let scene = store.scenes[item.id] {
                            ChainJourney(item: item, scene: scene, focus: $focus)
                        } else if item.kind == .chain {
                            ChainRows(item: item, focus: $focus)
                        } else {
                            Fitted { AnswerText(text: item.slots.first ?? "", original: item.original(at: 0), why: item.why(at: 0)) }
                        }
                    case .relations:
                        RelationPager(relations: relations, current: item.id, open: { if $0 != item.id { open($0) } })
                    case .roots:
                        RootsPager(links: links)
                    case .picture:
                        ItemPicture(item: item)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                HStack(spacing: 10) {
                    Button {
                        router.study([item.id])
                    } label: {
                        Label("이것만 외우기", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    Button {
                        store.toggleKnown(item)
                    } label: {
                        Label("외웠음", systemImage: store.isKnown(item) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(store.isKnown(item) ? Theme.known : Theme.ink)
                    }
                    .buttonStyle(OutlineButtonStyle())
                    .fixedSize()
                    .accessibilityAddTraits(store.isKnown(item) ? [.isSelected] : [])
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
            .background(Theme.background)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    // A textbook figure or the learner's own sketch, to remember the item by.
                    if hasOwnPicture {
                        Menu {
                            PhotosPicker(selection: $picked, matching: .images) {
                                Label("그림 바꾸기", systemImage: "photo")
                            }
                            Button("그림 지우기", systemImage: "trash", role: .destructive) {
                                store.setPicture(nil, for: item.id)
                            }
                        } label: {
                            Label("그림", systemImage: "photo")
                        }
                    } else {
                        PhotosPicker(selection: $picked, matching: .images) {
                            Label("그림 붙이기", systemImage: "photo.badge.plus")
                        }
                    }
                }
                if item.isMine {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("고치기", systemImage: "pencil") {
                            router.editor = EditorRequest(item: item, region: item.region ?? .chest)
                        }
                    }
                }
            }
            .onChange(of: picked) { _, newValue in
                guard let newValue else { return }
                Task {
                    if let data = try? await newValue.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                        store.setPicture(image, for: itemID)
                        page = .picture
                    }
                    picked = nil
                }
            }
        } else {
            ContentUnavailableView("항목이 없습니다", systemImage: "questionmark.folder")
        }
    }

    private func pages(for item: StudyItem, hasRelations: Bool, hasRoots: Bool, hasPicture: Bool) -> [(value: Page, title: String)] {
        var pages = [(Page.content, item.kind == .chain ? String(localized: "사슬") : String(localized: "카드"))]
        if hasRelations { pages.append((.relations, String(localized: "관계"))) }
        if hasRoots { pages.append((.roots, String(localized: "어원"))) }
        if hasPicture { pages.append((.picture, String(localized: "그림"))) }
        return pages
    }

    private func status(of item: StudyItem) -> String {
        guard let recall = store.recall(for: item) else { return String(localized: "아직 안 본 것") }
        let percent = Int((recall.retention * 100).rounded())
        if recall.daysUntilDue <= 0 { return String(localized: "예상 기억 \(percent)% · 다시 볼 때") }
        return String(localized: "예상 기억 \(percent)% · \(recall.daysUntilDue)일 뒤 복습")
    }
}
