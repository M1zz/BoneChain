import SwiftUI

/// The whole app on one screen: the body with its chains, or the subjects with their cards, and today's review.
struct HomeView: View {
    private enum Mode: String {
        case body, relations, subjects
    }

    private enum Route: Hashable {
        case library
        case subject(Subject)
    }

    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.openURL) private var openURL
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    @AppStorage("homeMode") private var mode = Mode.body
    /// The region shown enlarged. `nil` shows the whole skeleton.
    @State private var zoomed: BodyRegion?
    /// The chain whose bone is marked on the enlarged region.
    @State private var selected: String?
    /// Bone, muscle or organ. Starts at the organ, where all three are in the picture.
    @State private var layer = 2
    /// Shows a region that has a map as a plain list instead.
    @State private var showsList = false
    @State private var confirmReset = false
    @State private var showsNotice = false
    @State private var showsSupport = false
    @State private var choosesSubjects = false
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            GeometryReader { geometry in
                let isWide = geometry.size.width > geometry.size.height

                VStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Switcher(options: modes, selection: Binding(get: { shownMode }, set: { mode = $0 }))
                        NavigationLink(value: Route.library) {
                            corner("찾아보기", symbol: "magnifyingglass")
                        }
                        Menu {
                            Button("내 사슬 만들기", systemImage: "plus") {
                                router.editor = EditorRequest(item: nil, region: zoomed ?? .chest)
                            }
                            Button("공부할 과목 고르기", systemImage: "switch.2") { choosesSubjects = true }
                            Picker("용어 표시", systemImage: "character.bubble", selection: $order) {
                                ForEach(TermOrder.allCases, id: \.self) { Text($0.title) }
                            }
                            .pickerStyle(.menu)
                            Button("내용 안내", systemImage: "info.circle") { showsNotice = true }
                            Button("의견과 지원", systemImage: "envelope") { showsSupport = true }
                            Button("학습 기록 지우기", systemImage: "trash", role: .destructive) {
                                confirmReset = true
                            }
                        } label: {
                            corner("설정", symbol: "ellipsis")
                        }
                    }
                    Group {
                        switch shownMode {
                        case .body: bodyPage(isWide: isWide)
                        case .relations: RelationAtlas { path.append($0) }
                        case .subjects: SubjectGrid(columns: isWide ? 4 : 2) { path.append(Route.subject($0)) } choose: { choosesSubjects = true }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    startBar
                        .transaction { $0.animation = nil }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .background(Theme.background)
            // Search and settings sit beside the tabs, so the picture gets the height of a navigation bar.
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { id in
                ItemDetailView(itemID: id) { path.append($0) }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .library: LibraryView()
                case .subject(let subject): DeckView(subject: subject)
                }
            }
            .sheet(isPresented: $choosesSubjects) { SubjectPicker() }
            .sheet(isPresented: $showsSupport) { SupportView() }
            // What was open may be among what was just turned off.
            .onChange(of: store.hiddenDecks) {
                selected = nil
                showsList = false
            }
            .alert("내용 안내", isPresented: $showsNotice) {
                Button("간호 교재 보기(OpenStax)") { openURL(URL(string: "https://openstax.org/subjects/nursing")!) }
                Button("닫기", role: .cancel) {}
            } message: {
                Text("기본 내용은 전공자 감수를 받지 않은 초안입니다. 시험과 실습 전에 교재와 기관 지침으로 확인하세요. 환자 처치의 근거로 쓰지 마세요. 학습 기록은 개발자에게 보내지 않습니다.")
            }
            .confirmationDialog("학습 기록을 모두 지울까요?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("지우기", role: .destructive) { store.resetReviews() }
                Button("취소", role: .cancel) {}
            } message: {
                Text("내가 만든 사슬은 남습니다.")
            }
            .sensoryFeedback(.selection, trigger: zoomed)
            .sensoryFeedback(.selection, trigger: selected)
            #if DEBUG
            .task {
                // `-demoItem c1` opens that item, `-demoRegion c` enlarges that region, for screenshots.
                let defaults = UserDefaults.standard
                if let id = defaults.string(forKey: "demoItem") { path.append(id) }
                // `-demoSubjects YES` opens the switches, `-demoSubject YES` the medical terms.
                choosesSubjects = defaults.bool(forKey: "demoSubjects")
                if defaults.bool(forKey: "demoSubject") { path.append(Route.subject(.medicalTerms)) }
                if let raw = defaults.string(forKey: "demoRegion"), let region = BodyRegion(rawValue: raw) { open(region) }
                // `-demoSymptom c2` shows the symptoms of that chain on the map.
                if let id = defaults.string(forKey: "demoSymptom") { selected = id }
            }
            #endif
        }
    }

    private func corner(_ title: LocalizedStringKey, symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .labelStyle(.iconOnly)
            .font(.title3.weight(.semibold))
            .foregroundStyle(Theme.action)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
    }

    /// A page with nothing left to show gives up its tab.
    private var modes: [(value: Mode, title: String)] {
        var modes: [(value: Mode, title: String)] = []
        if store.showsBody { modes.append((.body, String(localized: "몸"))) }
        if !store.activeRelations.isEmpty { modes.append((.relations, String(localized: "관계"))) }
        return modes + [(.subjects, String(localized: "과목"))]
    }

    private var shownMode: Mode { modes.contains { $0.value == mode } ? mode : .subjects }

    // MARK: - Body

    @ViewBuilder
    private func bodyPage(isWide: Bool) -> some View {
        if let zoomed, let map = map(of: zoomed) {
            RegionExplorer(map: map, isWide: isWide, selected: $selected) {
                withAnimation(.snappy) {
                    showsList = true
                    selected = store.chains(in: zoomed).first?.id
                }
            } close: {
                withAnimation(.snappy) { self.zoomed = nil }
            }
        } else if let zoomed {
            let chains = store.chains(in: zoomed)
            let layout = isWide ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(spacing: 12))

            layout {
                RegionCard(region: zoomed, item: chains.first { $0.id == selected }, layer: $layer) {
                    withAnimation(.snappy) {
                        // Out of the list means back to the map it was opened from.
                        if showsList {
                            showsList = false
                            selected = nil
                        } else {
                            self.zoomed = nil
                        }
                    }
                }
                // The chains take the height they need; the picture gets all the rest.
                ChainPicker(chains: chains, selected: $selected)
                    .frame(maxWidth: isWide ? 360 : .infinity)
                    .fixedSize(horizontal: false, vertical: !isWide)
            }
        } else {
            BodyMapView(open: open)
                .padding(10)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.stage, in: RoundedRectangle(cornerRadius: 28))
        }
    }

    private func map(of region: BodyRegion) -> RegionMap? {
        showsList ? nil : store.maps.first { $0.region == region }
    }

    private func open(_ region: BodyRegion) {
        withAnimation(.snappy) {
            zoomed = region
            showsList = false
            // On a map nothing is chosen until the learner has found where it starts.
            selected = map(of: region) == nil ? store.chains(in: region).first?.id : nil
            layer = 2
        }
    }

    // MARK: - Start

    /// Nothing new starts by itself: the learner opens a region, a relation or a subject and picks from it.
    /// Only reviews are chosen by the app, because the forgetting curve sets them.
    @ViewBuilder
    private var startBar: some View {
        let due = store.dueCount

        if shownMode == .body, let zoomed, let item = store.chains(in: zoomed).first(where: { $0.id == selected }) {
            let unseen = store.chains(in: zoomed).filter { !store.isStarted($0) }

            HStack(spacing: 10) {
                Button {
                    router.study([item.id])
                } label: {
                    // Breaks before a bracket rather than inside it.
                    let title = item.title.replacingOccurrences(of: "(", with: "\u{200B}(")

                    Text(store.isStarted(item) ? String(localized: "\(title) 다시 떠올리기") : String(localized: "\(title) 외우기"))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                if unseen.count > 1 {
                    Button {
                        router.study(unseen.map(\.id))
                    } label: {
                        Text("\(unseen.count)개 모두 외우기")
                    }
                    .buttonStyle(OutlineButtonStyle())
                    .fixedSize()
                }
            }
            // Swapped at once, so two bars never show on top of each other.
            .transition(.identity)
        } else if due > 0, zoomed == nil || shownMode != .body {
            Button {
                router.study(store.dueSession())
            } label: {
                Label("잊기 전에 \(due)개 다시 보기", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())
            .transition(.identity)
        }
    }
}

/// One region enlarged on the bone, muscle or organ of the chosen chain, with its name.
private struct RegionCard: View {
    @Environment(Store.self) private var store
    let region: BodyRegion
    let item: StudyItem?
    @Binding var layer: Int
    let close: () -> Void

    var body: some View {
        let scene = item.flatMap { store.scenes[$0.id] }

        VStack(spacing: 10) {
            HStack(spacing: 12) {
                Button(action: close) {
                    Label("온몸", systemImage: "chevron.left")
                        .labelStyle(.iconOnly)
                        .font(.body.weight(.bold))
                        .frame(width: 44, height: 40)
                        .background(Color.white.opacity(0.14), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                if scene != nil {
                    SlotRail(focus: $layer, count: 3, isOnStage: true)
                } else {
                    Spacer()
                }
            }
            // The picture is what this screen is for, so on a small phone the original term gives way to it.
            ViewThatFits(in: .vertical) {
                page(scene: scene, allowsOriginal: true)
                page(scene: scene, allowsOriginal: false)
            }
        }
        .foregroundStyle(Theme.bone)
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.stage, in: RoundedRectangle(cornerRadius: 28))
    }

    private func page(scene: ChainScene?, allowsOriginal: Bool) -> some View {
        // No gap: the line from the spot ends on the name it belongs to.
        VStack(spacing: 0) {
            Group {
                if let item, let scene {
                    ChainStage(item: item, scene: scene, step: layer, hasLeader: true)
                } else {
                    SkeletonView(focus: region.zoomRect, lit: region)
                        .overlay {
                            if let pin = item?.pinPoint {
                                GeometryReader { geometry in
                                    PointLeader(point: DrawingSpace(focus: region.zoomRect, size: geometry.size).point(pin), bottom: geometry.size.height)
                                }
                                .accessibilityHidden(true)
                            }
                        }
                }
            }
            .frame(minHeight: allowsOriginal ? 130 : 0, maxHeight: .infinity)
            if let item {
                HStack(alignment: .center, spacing: 10) {
                    // The chain's own name is already on its chip and on the start button.
                    PlaceName(item: item, slot: scene == nil ? 0 : layer, showsTitle: false, allowsOriginal: allowsOriginal)
                        .transaction { $0.animation = nil }
                    NavigationLink(value: item.id) {
                        Label("열기", systemImage: "chevron.right")
                            .labelStyle(.iconOnly)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(Theme.onBone)
                            .frame(width: 44, height: 44)
                            .background(Theme.bone, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.pin, lineWidth: 2.5))
            }
        }
    }
}

/// The chains of a region. Choosing one marks its bone on the picture.
private struct ChainPicker: View {
    @Environment(Store.self) private var store
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    let chains: [StudyItem]
    @Binding var selected: String?
    @State private var page = 0

    private let perPage = 6

    var body: some View {
        let count = max(1, (chains.count + perPage - 1) / perPage)
        let current = min(page, count - 1)
        let shown = Array(chains.dropFirst(current * perPage).prefix(perPage))

        VStack(alignment: .leading, spacing: 8) {
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(Array(stride(from: 0, to: shown.count, by: 2)), id: \.self) { start in
                    GridRow {
                        ForEach(shown[start..<min(start + 2, shown.count)]) { item in
                            chip(item)
                        }
                    }
                }
            }
            PageBar(page: current, count: count) { page = $0 }
        }
    }

    /// A check means learned, a red arrow means it is time to review. Nothing means not studied yet.
    private func chip(_ item: StudyItem) -> some View {
        let isOn = item.id == selected

        return Button {
            withAnimation(.snappy) { selected = item.id }
        } label: {
            HStack(spacing: 8) {
                if store.isStarted(item) {
                    Image(systemName: store.isDue(item) ? "arrow.clockwise.circle.fill" : "checkmark.circle.fill")
                        .foregroundStyle(store.isDue(item) ? Theme.boxFill : Theme.action)
                        .accessibilityHidden(true)
                }
                Text(order.name(item.title, item.titleEn))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(Theme.soft, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(isOn ? Theme.ink : Color.clear, lineWidth: 2))
            .contentShape(.hoverEffect, RoundedRectangle(cornerRadius: 14))
            .hoverEffect(.highlight)
        }
        .buttonStyle(.plain)
        .accessibilityValue(store.subtitle(for: item))
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}

/// Every subject in use as a tile. Tapping one shows its cards to choose from.
private struct SubjectGrid: View {
    @Environment(Store.self) private var store
    let columns: Int
    let open: (Subject) -> Void
    let choose: () -> Void

    var body: some View {
        let subjects = Subject.all.filter { $0.decks.contains { store.isOn($0) } }
        let hidden = store.hiddenDecks.count

        VStack(spacing: 8) {
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(Array(stride(from: 0, to: subjects.count, by: columns)), id: \.self) { start in
                    GridRow {
                        ForEach(subjects[start..<min(start + columns, subjects.count)]) { subject in
                            tile(subject)
                        }
                        // Keeps a lone tile at the width of the others.
                        ForEach(0..<max(0, start + columns - subjects.count), id: \.self) { _ in Color.clear }
                    }
                    .frame(maxHeight: 160)
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
            Button(action: choose) {
                Label(hidden == 0 ? String(localized: "공부할 과목 고르기") : String(localized: "공부할 과목 고르기 · \(hidden)개 꺼짐"), systemImage: "switch.2")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(OutlineButtonStyle())
        }
    }

    private func tile(_ subject: Subject) -> some View {
        let decks = subject.decks.filter { store.isOn($0) }
        let cards = decks.flatMap { store.cards(in: $0) }
        let started = cards.filter { store.isStarted($0) }.count
        let due = cards.filter { store.isDue($0) }.count

        return Button {
            open(subject)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(subject.title)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    Spacer(minLength: 0)
                    if due > 0 {
                        Text(verbatim: "\(due)")
                            .font(.body.weight(.bold).monospacedDigit())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .background(Theme.boxFill, in: Capsule())
                            .accessibilityLabel("복습 \(due)개")
                    }
                }
                Text(subject.decks.count > 1 ? decks.map(\.title).joined(separator: ", ") : subject.decks[0].subtitle)
                    .font(.body)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .foregroundStyle(Theme.dim)
                Spacer(minLength: 2)
                ProgressView(value: Double(started), total: Double(max(cards.count, 1)))
                    .tint(Theme.boxFill)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.soft, in: RoundedRectangle(cornerRadius: 16))
            .contentShape(.hoverEffect, RoundedRectangle(cornerRadius: 16))
            .hoverEffect(.lift)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(subject.title) 카드, \(cards.count)개 중 \(started)개 시작")
    }
}
