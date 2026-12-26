import SwiftUI

extension Relation.Kind {
    var title: String {
        switch self {
        case .place: return String(localized: "위치")
        case .cause: return String(localized: "원인")
        case .symptom: return String(localized: "증상")
        case .care: return String(localized: "간호")
        case .compare: return String(localized: "비교")
        }
    }

    private var tone: Int {
        switch self {
        case .place: return 0
        case .compare: return 1
        case .cause: return 2
        case .symptom: return 3
        case .care: return 4
        }
    }

    /// The same colors the chain uses for its slots.
    var background: Color { Theme.slotBackground[tone] }
    var foreground: Color { Theme.slotForeground[tone] }
}

/// A map of related items: the shared reason in the middle, the items around it, tied by cords.
/// Items, cords and hub each have their own band, so nothing can overlap.
struct RelationBoard: View {
    @Environment(Store.self) private var store
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    let relation: Relation
    /// The item being studied, outlined on the map.
    var current: String?
    /// Hides what sets each item apart until it is tapped.
    var isCovered = false
    var open: ((String) -> Void)?
    @State private var revealed: Set<String> = []

    private static let cordHeight: CGFloat = 26

    var body: some View {
        GeometryReader { geometry in
            let members = relation.members
            // A wide screen has room for everything in one row below the hub.
            let topCount = geometry.size.width > geometry.size.height ? 0 : (members.count + 1) / 2
            let top = Array(members.prefix(topCount))
            let bottom = Array(members.dropFirst(topCount))

            VStack(spacing: 0) {
                if !top.isEmpty {
                    row(top)
                    cords(count: top.count, pointsUp: true)
                }
                hub
                cords(count: bottom.count, pointsUp: false)
                row(bottom)
            }
        }
        .onChange(of: isCovered) { revealed = [] }
    }

    private var hub: some View {
        let term = order.pair(relation.title, relation.titleEn)

        return VStack(spacing: 2) {
            Text(term.first)
                .font(.title3.weight(.black))
            if let second = term.second {
                Text(second)
                    .font(.body.weight(.semibold))
                    .lineLimit(1)
            }
            Text(relation.why)
                .font(.body)
        }
        .multilineTextAlignment(.center)
        .minimumScaleFactor(0.8)
        .foregroundStyle(relation.kind.foreground)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(relation.kind.background, in: RoundedRectangle(cornerRadius: 20))
        .fixedSize(horizontal: false, vertical: true)
        .layoutPriority(1)
        .accessibilityElement(children: .combine)
    }

    private func cords(count: Int, pointsUp: Bool) -> some View {
        Cords(count: count, pointsUp: pointsUp)
            .stroke(relation.kind.background, style: StrokeStyle(lineWidth: 5, lineCap: .round))
            .frame(height: Self.cordHeight)
            .accessibilityHidden(true)
    }

    private func row(_ members: [Relation.Member]) -> some View {
        HStack(spacing: 10) {
            ForEach(members) { member in
                if let item = store.item(id: member.id) {
                    node(member, item: item)
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func node(_ member: Relation.Member, item: StudyItem) -> some View {
        let hides = isCovered && !revealed.contains(member.id)

        return Button {
            if hides {
                withAnimation(.snappy) { _ = revealed.insert(member.id) }
            } else {
                open?(member.id)
            }
        } label: {
            VStack(spacing: 4) {
                ItemVisual(item: item, symbol: member.symbol)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                // May break before a bracket, so "(COPD)" stays whole.
                Text(order.name(item.title, item.titleEn).replacingOccurrences(of: "(", with: "\u{200B}("))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(3)
                    .layoutPriority(1)
                Text(hides ? String(localized: "무엇이 다를까요?") : member.note)
                    .font(.body.weight(.heavy))
                    .foregroundStyle(hides ? Theme.dim : Theme.ink)
                    .lineLimit(2)
                    .padding(.vertical, 2)
                    .frame(maxWidth: .infinity)
                    .overlay {
                        if hides {
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Theme.ink, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                        }
                    }
                    .layoutPriority(1)
            }
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.75)
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.soft, in: RoundedRectangle(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(member.id == current ? Theme.pin : relation.kind.background.opacity(0.5),
                                  lineWidth: member.id == current ? 4 : 1.5)
            }
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// Curves from the middle of the hub to the middle of each item in an evenly split row.
private struct Cords: Shape {
    let count: Int
    let pointsUp: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let hubY = pointsUp ? rect.maxY : rect.minY
        let itemY = pointsUp ? rect.minY : rect.maxY
        for index in 0..<count {
            let x = rect.width * (CGFloat(index) + 0.5) / CGFloat(count)
            path.move(to: CGPoint(x: rect.midX, y: hubY))
            path.addCurve(to: CGPoint(x: x, y: itemY),
                          control1: CGPoint(x: rect.midX, y: rect.midY),
                          control2: CGPoint(x: x, y: rect.midY))
        }
        return path
    }
}

/// What an item looks like: its picture, its place on the skeleton, or a symbol.
struct ItemVisual: View {
    @Environment(Store.self) private var store
    let item: StudyItem
    var symbol: String?

    var body: some View {
        if let image = store.picture(for: item) {
            Color.white
                .overlay {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .padding(4)
                }
                .clipShape(RoundedRectangle(cornerRadius: 12))
        } else if let scene = store.scenes[item.id] {
            ChainStage(item: item, scene: scene, step: 2)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        } else if let region = item.region {
            SkeletonView(focus: region.zoomRect, lit: region, pin: item.pinPoint)
                .padding(4)
                .background(Theme.mapRed, in: RoundedRectangle(cornerRadius: 12))
        } else {
            Image(systemName: symbol ?? "rectangle.on.rectangle")
                .resizable()
                .scaledToFit()
                .foregroundStyle(Theme.boxFill)
                .frame(maxWidth: 72, maxHeight: 72)
                .padding(6)
        }
    }
}

/// Relation maps one at a time, with a switch that turns the map into a quiz.
struct RelationPager: View {
    let relations: [Relation]
    var current: String?
    var open: ((String) -> Void)?
    /// Studies every item on the map. Left out where a session is already running.
    var study: (([String]) -> Void)?
    @State private var page = 0
    @State private var isCovered = false

    var body: some View {
        let shown = min(page, max(relations.count - 1, 0))

        VStack(spacing: 10) {
            if relations.indices.contains(shown) {
                let relation = relations[shown]

                RelationBoard(relation: relation, current: current, isCovered: isCovered, open: open)
                    .id(relation.id)
                // Names beside the icons where there is room, icons alone where there is not.
                ViewThatFits(in: .horizontal) {
                    controls(relation, shown: shown).labelStyle(.titleAndIcon)
                    controls(relation, shown: shown).labelStyle(.iconOnly)
                }
            }
        }
    }

    private func controls(_ relation: Relation, shown: Int) -> some View {
        HStack(spacing: 8) {
            Button(isCovered ? "모두 보기" : "가리기", systemImage: isCovered ? "eye" : "eye.slash") {
                withAnimation(.snappy) { isCovered.toggle() }
            }
            if let study {
                Button("외우기", systemImage: "play.fill") { study(relation.members.map(\.id)) }
            }
            PageBar(page: shown, count: relations.count) { page = $0 }
        }
        .font(.body.weight(.semibold))
        .lineLimit(1)
        .buttonStyle(.bordered)
    }
}

/// Every relation map, grouped by what ties the items together.
struct RelationAtlas: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @AppStorage("relationKind") private var kind = Relation.Kind.cause
    let open: (String) -> Void

    var body: some View {
        let relations = store.activeRelations
        let kinds = Relation.Kind.allCases.filter { kind in relations.contains { $0.kind == kind } }
        let shown = kinds.contains(kind) ? kind : kinds.first ?? kind

        VStack(spacing: 10) {
            Switcher(options: kinds.map { ($0, $0.title) }, selection: Binding(get: { shown }, set: { kind = $0 }))
            RelationPager(relations: relations.filter { $0.kind == shown }, open: open) { router.study($0) }
                .id(shown)
        }
    }
}
