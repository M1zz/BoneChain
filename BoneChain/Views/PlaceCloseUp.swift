import SwiftUI

/// One bone, muscle or organ on the whole screen. Choosing a part moves in on it and says what to remember.
/// Where there is more to know than the structure, the same picture also tells how it works and what goes wrong.
struct PlaceCloseUp: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(Store.self) private var store
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    let spot: RegionMap.Spot
    let detail: PlaceDetail
    let layers: [PlaceLayer]
    /// Called with the items to study just before the close-up closes.
    let study: ([String]) -> Void
    @State private var chosen: Int?
    @State private var deck: CardDeck?
    @State private var page = 0

    private var layer: PlaceLayer { layers.first { $0.deck == deck } ?? layers[0] }

    var body: some View {
        GeometryReader { geometry in
            let isWide = geometry.size.width > geometry.size.height
            let layout = isWide ? AnyLayout(HStackLayout(spacing: 24)) : AnyLayout(VStackLayout(spacing: 12))

            layout {
                if !isWide {
                    header
                    switcher
                }
                picture
                VStack(spacing: isWide ? 24 : 12) {
                    if isWide {
                        header
                        switcher
                    }
                    if layer.deck == .anatomy {
                        parts(columns: isWide ? 1 : 2)
                    } else {
                        facts(layer.items)
                    }
                }
                .frame(maxWidth: isWide ? 360 : .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(Theme.bone)
        .padding(16)
        .background(Theme.stage.ignoresSafeArea())
        .sensoryFeedback(.selection, trigger: chosen)
        #if DEBUG
        // `-demoLayer py` opens that layer, for screenshots.
        .onAppear { deck = UserDefaults.standard.string(forKey: "demoLayer").flatMap(CardDeck.init) }
        #endif
    }

    @ViewBuilder
    private var switcher: some View {
        if layers.count > 1 {
            Switcher(options: layers.map { ($0.deck, $0.deck.title) }, selection: Binding(get: { layer.deck }, set: { new in
                deck = new
                chosen = nil
                page = 0
            }), isOnStage: true)
        }
    }

    // MARK: - How it works, what goes wrong

    /// One fact at a time. As tall as the longest, so the picture holds still while the pages turn.
    private func facts(_ items: [StudyItem]) -> some View {
        let shown = min(page, items.count - 1)

        return VStack(spacing: 12) {
            ZStack(alignment: .topLeading) {
                ForEach(items.indices, id: \.self) { index in
                    fact(items[index])
                        .opacity(index == shown ? 1 : 0)
                        .accessibilityHidden(index != shown)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
            HStack(spacing: 12) {
                if items.count > 1 {
                    PageBar(page: shown, count: items.count) { page = $0 }
                        // The stage is dark whatever the setting.
                        .environment(\.colorScheme, .dark)
                }
                Button {
                    study(items.map(\.id))
                    dismiss()
                } label: {
                    Text("\(items.count)개 외우기")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .transaction { $0.animation = nil }
    }

    /// A card with its answer, or a disease with its symptoms.
    private func fact(_ item: StudyItem) -> some View {
        let slot = item.kind == .chain ? 3 : 0
        let title = order.pair(item.title, item.titleEn)
        let answer = order.pair(item.slots[slot], item.original(at: slot))

        return Fitted {
            VStack(alignment: .leading, spacing: 3) {
                Text(title.first)
                    .font(.title3.weight(.heavy))
                if let second = title.second {
                    Text(second)
                        .opacity(0.8)
                }
                Text(answer.first)
                    .fontWeight(.bold)
                    .foregroundStyle(Theme.pin)
                    .padding(.top, 5)
                if let second = answer.second { Text(second) }
                Text(item.why(at: slot))
                    .opacity(0.8)
                    .padding(.top, 5)
            }
            .font(.body)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The name of the place, or of the chosen part with its note. As tall as the longest, so the picture holds still.
    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack(alignment: .topLeading) {
                title(spot.name, spot.nameEn, note: nil)
                    .opacity(chosen == nil ? 1 : 0)
                    .accessibilityHidden(chosen != nil)
                ForEach(detail.parts.indices, id: \.self) { index in
                    let part = detail.parts[index]

                    title(part.name, part.nameEn, note: part.note)
                        .opacity(chosen == index ? 1 : 0)
                        .accessibilityHidden(chosen != index)
                }
            }
            .transaction { $0.animation = nil }
            KnownButton(isOn: store.known.contains(spot.id)) { store.toggleKnown(spot) }
            Button { dismiss() } label: {
                Label("닫기", systemImage: "xmark")
                    .labelStyle(.iconOnly)
                    .font(.title3.weight(.bold))
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.14), in: Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private func title(_ name: String, _ original: String, note: String?) -> some View {
        let term = order.pair(name, original)

        return VStack(alignment: .leading, spacing: 2) {
            Text(term.first)
                .font(.title2.weight(.heavy))
            if let second = term.second {
                Text(second)
                    .font(.body.weight(.medium))
                    .opacity(0.8)
            }
            if let note {
                Text(note)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.pin)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var picture: some View {
        GeometryReader { geometry in
            let space = DrawingSpace(focus: focus, size: geometry.size)
            let frame = detail.frame
            let origin = space.point(frame.origin)

            ZStack(alignment: .topLeading) {
                if let image = UIImage(named: "detail_\(spot.id).heic") {
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: frame.width * space.scale, height: frame.height * space.scale)
                        .offset(x: origin.x, y: origin.y)
                }
                // The numbers belong to the names below, which only anatomy has.
                ForEach(layer.deck == .anatomy ? detail.parts.indices : 0..<0, id: \.self) { index in
                    Button { choose(index) } label: {
                        StepMark(number: index + 1)
                            .opacity(chosen == nil || chosen == index ? 1 : 0.5)
                    }
                    .buttonStyle(.plain)
                    .position(space.point(detail.parts[index].point))
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(.smooth(duration: 0.6)) { chosen = nil } }
        .accessibilityHidden(true)
    }

    /// The whole picture, or the chosen part at two and a half times its size.
    private var focus: CGRect {
        guard let chosen else { return detail.frame }
        let size = CGSize(width: detail.frame.width / 2.5, height: detail.frame.height / 2.5)
        let point = detail.parts[chosen].point
        return CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height)
    }

    private func choose(_ index: Int) {
        withAnimation(.smooth(duration: 0.6)) { chosen = chosen == index ? nil : index }
    }

    private func parts(columns: Int) -> some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach(Array(stride(from: 0, to: detail.parts.count, by: columns)), id: \.self) { start in
                GridRow {
                    ForEach(start..<min(start + columns, detail.parts.count), id: \.self) { index in
                        let isOn = chosen == index

                        Button { choose(index) } label: {
                            HStack(spacing: 8) {
                                StepMark(number: index + 1)
                                    .accessibilityHidden(true)
                                Text(order.shortName(detail.parts[index].name, detail.parts[index].nameEn))
                                    .font(.body.weight(.semibold))
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.75)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 10)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(Color.white.opacity(isOn ? 0.22 : 0.1), in: RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(isOn ? Theme.pin : .clear, lineWidth: 2.5))
                            .contentShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isOn ? [.isSelected] : [])
                    }
                }
            }
        }
    }
}
