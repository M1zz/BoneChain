import SwiftUI

/// A chain told on one picture. Each step moves the picture to what comes next: the bone, the muscle on it,
/// the organ under that, the places it is felt, and where the nurse acts. The sentence below says why it follows.
struct ChainJourney: View {
    let item: StudyItem
    let scene: ChainScene
    @Binding var focus: Int

    var body: some View {
        // The text keeps the height of its longest step, so the picture holds still while it moves.
        ViewThatFits(in: .vertical) {
            page(showsOriginal: true)
            page(showsOriginal: true).dynamicTypeSize(...DynamicTypeSize.large)
            page(showsOriginal: false).dynamicTypeSize(...DynamicTypeSize.large)
            page(showsOriginal: false, pictureHeight: 120).dynamicTypeSize(...DynamicTypeSize.large)
        }
    }

    private func page(showsOriginal: Bool, pictureHeight: CGFloat = 170) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ChainStage(item: item, scene: scene, step: focus)
                .frame(minHeight: pictureHeight, maxHeight: .infinity)
            SlotRail(focus: $focus)
                .transaction { $0.animation = nil }
            ZStack(alignment: .topLeading) {
                ForEach(item.slots.indices, id: \.self) { index in
                    StepText(item: item, scene: scene, index: index, allowsOriginal: showsOriginal)
                        .opacity(index == focus ? 1 : 0)
                        .accessibilityHidden(index != focus)
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .fixedSize(horizontal: false, vertical: true)
            // Only the picture moves. Text that fades would show two steps on top of each other.
            .transaction { $0.animation = nil }
        }
    }
}

/// The body with only what the current step is about at full strength.
struct ChainStage: View {
    @Environment(Store.self) private var store
    let item: StudyItem
    let scene: ChainScene
    let step: Int
    /// Ties the spot to the name under the picture. For the first three steps.
    var hasLeader = false

    var body: some View {
        GeometryReader { geometry in
            let space = DrawingSpace(focus: frame, size: geometry.size)

            ZStack(alignment: .topLeading) {
                SkeletonView(focus: frame, lit: item.region, isFaint: step > 1)
                    // Larger neighbours stretch the stack; without a size of its own the skeleton would slip from under them.
                    .frame(width: geometry.size.width, height: geometry.size.height)
                // What was reached stays behind as a trace: the muscle fades once the organ under it appears.
                arts(scene.organ, in: space, opacity: step < 2 ? 0 : (step == 4 ? 0.55 : 1))
                arts(scene.muscle, in: space, opacity: step == 1 ? 1 : (step == 2 ? 0.22 : 0))
                if hasLeader {
                    PointLeader(point: space.point(scene.namedPoint(at: step, pin: item.pinPoint)), bottom: geometry.size.height)
                } else if step < 2, let pin = item.pinPoint {
                    PinMark(size: 30)
                        .position(space.point(pin))
                        .transition(.opacity)
                }
                if step >= 3 {
                    marks(in: space)
                        .id(step)
                        // The old marks leave at once; the new ones wait until the picture has settled.
                        .transition(.asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.3).delay(0.45)), removal: .identity))
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
            .clipped()
        }
        .background(Theme.stage)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .accessibilityHidden(true)
    }

    private func arts(_ names: [String], in space: DrawingSpace, opacity: Double) -> some View {
        ForEach(names, id: \.self) { name in
            if let rect = store.artRects[name], let image = UIImage(named: "art_" + name) {
                let origin = space.point(rect.origin)

                Image(uiImage: image)
                    .resizable()
                    .frame(width: rect.width * space.scale, height: rect.height * space.scale)
                    .offset(x: origin.x, y: origin.y)
                    .opacity(opacity)
            }
        }
    }

    /// Symptoms spread from the organ along dashed lines; care is put where the hands go.
    private func marks(in space: DrawingSpace) -> some View {
        ZStack(alignment: .topLeading) {
            if step == 3 {
                let source = space.point(scene.sourcePoint)

                Path { path in
                    for place in scene.symptom.joined() {
                        path.move(to: source)
                        path.addLine(to: space.point(CGPoint(place)))
                    }
                }
                .stroke(Theme.pin, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [2, 6]))
                ForEach(scene.symptom.indices, id: \.self) { index in
                    ForEach(scene.symptom[index], id: \.self) { place in
                        StepMark(number: index + 1)
                            .position(space.point(CGPoint(place)))
                    }
                }
            } else {
                ForEach(scene.care.indices, id: \.self) { index in
                    if let place = scene.care[index].at {
                        StepMark(number: index + 1, symbol: scene.care[index].symbol)
                            .position(space.point(CGPoint(place)))
                    }
                }
            }
        }
    }

    /// The part of the drawing this step is about, with what it came from still in sight.
    private var frame: CGRect {
        let pin = item.pinPoint ?? scene.sourcePoint
        switch step {
        case 0: return Self.around([pin], side: 120)
        case 1: return scene.muscle.compactMap { store.artRects[$0] }.reduce(Self.around([pin], side: 40)) { $0.union($1) }.insetBy(dx: -10, dy: -10)
        case 2: return scene.organ.compactMap { store.artRects[$0] }.reduce(Self.around([pin], side: 40)) { $0.union($1) }.insetBy(dx: -8, dy: -8)
        case 3: return Self.around(scene.symptom.joined().map { CGPoint($0) }, side: 90)
            .union(Self.around([scene.sourcePoint], side: 44))
        default: return Self.around(scene.care.compactMap { $0.at.map { CGPoint($0) } }, side: 110)
        }
    }

    /// The smallest rectangle around the points, with room for a mark at its edge and never less than `side`.
    private static func around(_ points: [CGPoint], side: CGFloat) -> CGRect {
        guard let first = points.first else { return SkeletonView.whole }
        let box = points.reduce(CGRect(origin: first, size: .zero)) { $0.union(CGRect(origin: $1, size: .zero)) }
        // Taller spans are drawn smaller, so their marks need more of the drawing.
        let margin = max(14, box.height * 0.08)
        let grown = box.insetBy(dx: -margin, dy: -margin)
        return grown.insetBy(dx: min(0, (grown.width - side) / 2), dy: min(0, (grown.height - side) / 2))
    }
}

/// A mark on a spot and a line from it down to the name below the picture.
struct PointLeader: View {
    let point: CGPoint
    let bottom: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Theme.pin)
                .frame(width: 2.5, height: max(0, bottom - point.y))
                // Bone and organ are light and red; the dark edge keeps the line readable on both.
                .background(Theme.stage.opacity(0.7).padding(.horizontal, -1.5))
                .offset(x: point.x - 1.25, y: point.y)
            PinMark(size: 26)
                .offset(x: point.x - 13, y: point.y - 13)
        }
    }
}

/// A numbered spot on the body. Care also shows what is done there.
struct StepMark: View {
    let number: Int
    var symbol: String?

    var body: some View {
        Group {
            if let symbol {
                Image(systemName: symbol)
                    .foregroundStyle(.white)
            } else {
                Text(verbatim: "\(number)")
                    .foregroundStyle(Theme.slotForeground[3])
            }
        }
        .font(.system(size: 15, weight: .black))
        .frame(width: 28, height: 28)
        .background(symbol == nil ? Theme.pin : Theme.slotBackground[4], in: Circle())
        .overlay(Circle().stroke(.white, lineWidth: 2))
    }
}

/// The steps on one cord. Only the current step is in colour. Tapping a step goes there.
struct SlotRail: View {
    @Binding var focus: Int
    var count = StudyItem.slotCount
    /// On the dark picture card rather than on the page.
    var isOnStage = false

    var body: some View {
        let names = Array(StudyItem.slotNames.prefix(count))

        // Each step is as wide as its word; the cord takes up what is left.
        HStack(spacing: 0) {
            ForEach(names.indices, id: \.self) { index in
                let isOn = index == focus

                if index > 0 { Spacer(minLength: 3) }
                Button {
                    withAnimation(.smooth(duration: 0.7)) { focus = index }
                } label: {
                    Text(names[index])
                        .font(.body.weight(isOn ? .black : .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(isOn ? Theme.slotForeground[index] : (isOnStage ? Theme.bone : Theme.dim))
                        .padding(.horizontal, 5)
                        .frame(minWidth: 44, minHeight: 36)
                        // The rest take the colour behind them, which only keeps the cord from crossing the word.
                        .background(isOn ? Theme.slotBackground[index] : (isOnStage ? Theme.stage : Theme.background), in: Capsule())
                        .overlay(Capsule().stroke(isOn ? (isOnStage ? .white : Theme.ink) : .clear, lineWidth: 2))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? [.isSelected] : [])
            }
        }
        .background(Theme.cord.frame(height: 4))
    }
}

/// Why this step follows from the last, then the step itself.
struct StepText: View {
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    let item: StudyItem
    let scene: ChainScene
    let index: Int
    let allowsOriginal: Bool

    /// Without room for both, the sentence is shown in Korean: here the meaning matters more than the name.
    private var term: (first: String, second: String?) {
        (allowsOriginal ? order : .koreanOnly).pair(item.slots[index], item.original(at: index))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !item.why(at: index).isEmpty {
                Label(item.why(at: index), systemImage: "link")
                    .font(.body)
                    .foregroundStyle(Theme.dim)
            }
            answer
                .foregroundStyle(Theme.ink)
            if let second = term.second {
                Text(second)
                    .font(.body)
                    .foregroundStyle(Theme.dim)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Symptoms and care carry the same number or symbol as their mark on the picture.
    @ViewBuilder
    private var answer: some View {
        let parts = ChainScene.parts(of: term.first)
        let symbols = index == 3 ? scene.symptom.indices.map { "\($0 + 1).circle.fill" } : (index == 4 ? scene.care.map(\.symbol) : [])

        if index >= 3, parts.count == symbols.count {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(parts.indices, id: \.self) { part in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: symbols[part])
                            .foregroundStyle(index == 3 ? Theme.pin : Theme.action)
                            .frame(width: 24)
                            .accessibilityHidden(true)
                        Text(parts[part])
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .font(.body.weight(.bold))
                }
            }
        } else {
            Text(term.first)
                .font(.title3.weight(.heavy))
        }
    }
}
