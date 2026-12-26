import SwiftUI

/// A region the learner lights up place by place. There are two ways to move, across a layer and through the layers,
/// and one thing that is not a move: a symptom, which bursts out of the place that causes it.
struct RegionExplorer: View {
    @Environment(Store.self) private var store
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    let map: RegionMap
    let isWide: Bool
    /// The chain whose symptoms are showing.
    @Binding var selected: String?
    let showList: () -> Void
    let close: () -> Void
    @State private var here: String
    @State private var previous: String?
    @State private var showsDetail = false
    /// Chosen in the close-up; the session opens once that has closed.
    @State private var toStudy: [String] = []
    @Environment(Router.self) private var router

    init(map: RegionMap, isWide: Bool, selected: Binding<String?>, showList: @escaping () -> Void, close: @escaping () -> Void) {
        self.map = map
        self.isWide = isWide
        _selected = selected
        self.showList = showList
        self.close = close
        var start = map.start
        #if DEBUG
        // `-demoSpot heart` starts at that place, for screenshots.
        start = UserDefaults.standard.string(forKey: "demoSpot") ?? start
        #endif
        _here = State(initialValue: start)
    }

    var body: some View {
        if let spot = map.spot(here) {
            let layout = isWide ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(spacing: 12))
            let item = selected.flatMap { store.item(id: $0) }

            layout {
                VStack(spacing: 10) {
                    header(spot)
                    // On a small phone the original term gives way to the picture.
                    ViewThatFits(in: .vertical) {
                        page(spot, item: item, pictureHeight: 150, allowsOriginal: true)
                        page(spot, item: item, pictureHeight: 0, allowsOriginal: false)
                    }
                }
                .foregroundStyle(Theme.bone)
                .padding(12)
                .background(Theme.stage, in: RoundedRectangle(cornerRadius: 28))
                Group {
                    if let item, let scene = store.scenes[item.id] {
                        Fitted { StepText(item: item, scene: scene, index: 3, allowsOriginal: false) }
                            .transition(.identity)
                    } else {
                        moves(from: spot)
                            .transition(.identity)
                    }
                }
                // Swapped at once: a fade would show the ways and the symptoms on top of each other.
                // The same height everywhere, so the map holds still while the learner moves on it.
                .frame(maxWidth: isWide ? 360 : .infinity, minHeight: 154, maxHeight: isWide ? .infinity : 154, alignment: isWide ? .leading : .topLeading)
            }
            .onAppear {
                store.visit(spot)
                #if DEBUG
                // `-demoDetail YES` opens the close-up, for screenshots.
                showsDetail = UserDefaults.standard.bool(forKey: "demoDetail")
                #endif
            }
            .fullScreenCover(isPresented: $showsDetail) {
                if !toStudy.isEmpty { router.study(toStudy) }
                toStudy = []
            } content: {
                if let detail = store.details.first(where: { $0.id == spot.id }) { PlaceCloseUp(spot: spot, detail: detail, layers: store.layers(of: spot)) { toStudy = $0 } }
            }
            .sensoryFeedback(.selection, trigger: here)
            .sensoryFeedback(.impact(weight: .heavy), trigger: selected) { _, new in new != nil }
        }
    }

    private func page(_ spot: RegionMap.Spot, item: StudyItem?, pictureHeight: CGFloat, allowsOriginal: Bool) -> some View {
        VStack(spacing: 0) {
            MapStage(map: map, spot: spot, item: item) { move(to: $0) }
                .onTapGesture { showsDetail = item == nil }
                .frame(minHeight: pictureHeight, maxHeight: .infinity)
            name(of: spot, item: item, allowsOriginal: allowsOriginal)
        }
    }

    private func move(to spot: RegionMap.Spot) {
        withAnimation(.smooth(duration: 0.7)) {
            previous = here
            here = spot.id
            selected = nil
            store.visit(spot)
        }
    }

    // MARK: - Header

    private func header(_ spot: RegionMap.Spot) -> some View {
        HStack(spacing: 12) {
            round("뒤로", symbol: "chevron.left") {
                if selected != nil {
                    withAnimation(.smooth(duration: 0.7)) { selected = nil }
                } else {
                    close()
                }
            }
            // How deep the learner is. It shows, it does not move: the ways are on the map.
            SlotRail(focus: .constant(spot.layer), count: 3, isOnStage: true)
                .allowsHitTesting(false)
            if !store.chains(in: map.region).isEmpty {
                round("목록으로 보기", symbol: "list.bullet", action: showList)
            }
        }
    }

    private func round(_ title: LocalizedStringKey, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
                .font(.body.weight(.bold))
                .frame(width: 44, height: 40)
                .background(Color.white.opacity(0.14), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Name

    /// Why this place follows from the last one, then its name. A symptom shows its chain's name instead.
    private func name(of spot: RegionMap.Spot, item: StudyItem?, allowsOriginal: Bool) -> some View {
        let term = item.map { order.pair($0.title, $0.titleEn) } ?? order.pair(spot.name, spot.nameEn)

        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(term.first)
                    .font(.title3.weight(.heavy))
                if allowsOriginal, let second = term.second {
                    Text(second)
                        .font(.body.weight(.medium))
                        .lineLimit(2)
                }
                if let reason = reason(for: spot, item: item) {
                    Text(reason)
                        .font(.body)
                        .opacity(0.85)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity, alignment: .leading)
            if let item {
                NavigationLink(value: item.id) {
                    disc("열기", symbol: "chevron.right")
                }
                .buttonStyle(.plain)
            } else {
                Button { showsDetail = true } label: {
                    disc("자세히 보기", symbol: "plus.magnifyingglass")
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(store.state(of: spot, in: map) == .known ? Theme.known : Theme.pin, lineWidth: 2.5))
        .transaction { $0.animation = nil }
    }

    private func disc(_ title: LocalizedStringKey, symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .labelStyle(.iconOnly)
            .font(.title3.weight(.bold))
            .foregroundStyle(Theme.onBone)
            .frame(width: 44, height: 44)
            .background(Theme.bone, in: Circle())
    }

    private func reason(for spot: RegionMap.Spot, item: StudyItem?) -> String? {
        if item != nil { return order.name(spot.name, spot.nameEn) }
        return previous.flatMap { map.why(from: $0, to: spot.id) }
    }

    // MARK: - Moves

    /// Only what can be reached from here, in the colours of the rail above: bone, muscle, organ.
    /// A bolt is a symptom, so a bone or muscle that causes nothing itself shows none.
    private func moves(from spot: RegionMap.Spot) -> some View {
        VStack(spacing: 8) {
            ForEach(RegionMap.Direction.allCases, id: \.self) { direction in
                let spots = map.neighbours(of: spot, direction)

                if !spots.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(spots) { next in
                            chip(next.shortName(in: order), tone: next.layer, state: store.state(of: next, in: map)) { move(to: next) }
                        }
                    }
                }
            }
            let items = spot.items.compactMap { store.item(id: $0) }.filter { store.isOn($0) }

            if !items.isEmpty {
                HStack(spacing: 8) {
                    ForEach(items) { item in
                        chip(order.name(item.title, item.titleEn), tone: 3, state: .seen) {
                            withAnimation(.smooth(duration: 0.7)) { selected = item.id }
                        }
                    }
                }
            }
        }
        .transaction { $0.animation = nil }
    }

    /// Faint until visited, in full colour after that, with a green edge once recalled.
    private func chip(_ name: String, tone: Int, state: PlaceState, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if tone == 3 {
                    Image(systemName: "bolt.fill")
                        .accessibilityHidden(true)
                }
                Text(name)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
            }
            .font(.body.weight(.semibold))
            .foregroundStyle(state == .unseen ? Theme.ink : Theme.slotForeground[tone])
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(Theme.slotBackground[tone].opacity(state == .unseen ? (tone == 0 ? 0.45 : 0.22) : 1), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(state == .known ? Theme.known : .clear, lineWidth: 4))
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .hoverEffect(.highlight)
        .accessibilityLabel("\(StudyItem.slotNames[tone]), \(name)")
        .accessibilityValue(state.label)
    }
}

/// The region in the dark, lit where the learner has been. It stays in place while the layers peel away;
/// only a symptom widens it, to show how far the pain travels.
private struct MapStage: View {
    @Environment(Store.self) private var store
    let map: RegionMap
    let spot: RegionMap.Spot
    /// Its symptoms spread from the spot.
    let item: StudyItem?
    let open: (RegionMap.Spot) -> Void

    var body: some View {
        GeometryReader { geometry in
            let focus = focus
            let space = DrawingSpace(focus: focus, size: geometry.size)
            let here = space.point(spot.point)

            ZStack(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    // Its own frame: a drawing larger than the picture would stretch the skeleton out of place.
                    SkeletonView(focus: focus, isFaint: true)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .opacity(0.6)
                    SkeletonView(focus: focus)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .mask(alignment: .topLeading) { bonesInLight(space) }
                        .opacity(spot.layer == 0 ? 1 : 0.3)
                    ForEach(map.spots.filter { $0.art != nil }) { art($0, in: space) }
                }
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
                .allowsHitTesting(false)
                if let item, let scene = store.scenes[item.id] {
                    SymptomBurst(source: here, symptoms: scene.symptom.map { $0.map { space.point(CGPoint($0)) } },
                                 markScale: geometry.size.height < 150 ? 0.8 : 1)
                        .id(item.id)
                        .transition(.asymmetric(insertion: .identity, removal: .opacity))
                } else {
                    ways(in: space)
                }
                // A symptom may be felt right where it starts, so its number takes the place of the mark.
                if item == nil {
                    PointLeader(point: here, bottom: geometry.size.height)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .contentShape(Rectangle())
        .accessibilityHidden(true)
    }

    private var focus: CGRect {
        let symptoms = item.flatMap { store.scenes[$0.id] }.map { $0.symptom.joined().map { CGPoint($0) } }
        let all = map.spots.map(\.point)
        let isLong = (all.map(\.y).max() ?? 0) - (all.map(\.y).min() ?? 0) > 150
        // An arm or a leg is too long to show large at once, so the picture follows the learner to the next places.
        let near = RegionMap.Direction.allCases.flatMap { map.neighbours(of: spot, $0) }.map(\.point)
            + [CGPoint(x: spot.point.x, y: spot.point.y - 45), CGPoint(x: spot.point.x, y: spot.point.y + 45)]
        let box = (symptoms ?? (isLong ? near : all)).reduce(CGRect(origin: spot.point, size: .zero)) { $0.union(CGRect(origin: $1, size: .zero)) }
        // Taller spans are drawn smaller, so the marks at their edge need more of the drawing.
        let margin = max(18, box.height * 0.14)
        return box.insetBy(dx: -margin, dy: -margin)
    }

    /// A pool of light around every bone the learner knows.
    private func bonesInLight(_ space: DrawingSpace) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(map.spots.filter { $0.layer == 0 }) { bone in
                let radius = 42 * space.scale
                let point = space.point(bone.point)

                RadialGradient(colors: [.black, .black, .black, .clear], center: .center, startRadius: 0, endRadius: radius)
                    .frame(width: radius * 2, height: radius * 2)
                    .offset(x: point.x - radius, y: point.y - radius)
                    .opacity(bone.id == spot.id ? 1 : store.brightness(of: bone, in: map))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// Muscles and organs show on their own layer. The muscle just passed stays as a trace over the organ.
    @ViewBuilder
    private func art(_ other: RegionMap.Spot, in space: DrawingSpace) -> some View {
        if let name = other.art, let rect = store.artRects[name], let image = UIImage(named: "art_" + name) {
            let origin = space.point(rect.origin)
            let light = store.brightness(of: other, in: map)

            Image(uiImage: image)
                .resizable()
                .frame(width: rect.width * space.scale, height: rect.height * space.scale)
                .offset(x: origin.x, y: origin.y)
                .opacity(other.id == spot.id ? 1 : (other.layer == spot.layer ? light * 0.6 : 0))
                .zIndex(other.id == spot.id ? 1 : 0)
        }
    }

    /// A circle on every place that can be reached from here, faint until the learner has been there.
    private func ways(in space: DrawingSpace) -> some View {
        let from = space.point(spot.point)

        return ZStack(alignment: .topLeading) {
            ForEach(reachable(in: space)) { other in
                let state = store.state(of: other, in: map)
                let to = space.point(other.point)

                Path { path in
                    path.move(to: from)
                    path.addLine(to: to)
                }
                .stroke(Theme.bone, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: state == .unseen ? [2, 7] : []))
                .opacity(state == .unseen ? 0.5 : 0.9)
                .allowsHitTesting(false)
                Button { open(other) } label: {
                    Circle()
                        .fill(Theme.slotBackground[other.layer])
                        .stroke(state == .known ? Theme.known : Theme.bone, lineWidth: state == .known ? 4 : 2)
                        .frame(width: 22, height: 22)
                        .opacity(state == .unseen ? 0.6 : 1)
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .position(to)
            }
        }
    }

    /// A muscle can lie right on its bone. Circles that would touch another one are left to the names below.
    private func reachable(in space: DrawingSpace) -> [RegionMap.Spot] {
        var taken = [space.point(spot.point)]

        return RegionMap.Direction.allCases.flatMap { map.neighbours(of: spot, $0) }.filter { other in
            let point = space.point(other.point)
            guard taken.allSatisfy({ hypot($0.x - point.x, $0.y - point.y) >= 44 }) else { return false }
            taken.append(point)
            return true
        }
    }
}

/// Dashes run out from the cause, then the numbered symptoms appear where they are felt.
private struct SymptomBurst: View {
    let source: CGPoint
    let symptoms: [[CGPoint]]
    /// Smaller on a small picture, so neighbouring numbers stay apart.
    let markScale: CGFloat
    @State private var reach: CGFloat = 0

    var body: some View {
        ZStack(alignment: .topLeading) {
            Path { path in
                for place in symptoms.joined() {
                    path.move(to: source)
                    path.addLine(to: place)
                }
            }
            .stroke(Theme.pin, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [2, 6]))
            .mask {
                Circle()
                    .frame(width: 2400, height: 2400)
                    .scaleEffect(reach)
                    .position(source)
            }
            ForEach(symptoms.indices, id: \.self) { index in
                ForEach(symptoms[index].indices, id: \.self) { place in
                    StepMark(number: index + 1)
                        .scaleEffect(reach > 0 ? markScale : 0.01)
                        .animation(.bouncy(duration: 0.4).delay(0.8 + Double(index) * 0.15), value: reach)
                        .position(symptoms[index][place])
                }
            }
        }
        // Starts once the picture has widened.
        .onAppear { withAnimation(.easeOut(duration: 1.4).delay(0.5)) { reach = 1 } }
    }
}
