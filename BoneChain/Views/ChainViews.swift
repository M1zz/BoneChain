import SwiftUI

/// Colored name of a chain slot: bone, muscle, organ, symptom or care.
struct SlotBadge: View {
    static let width: CGFloat = 92
    let index: Int

    var body: some View {
        let safe = min(index, Theme.slotBackground.count - 1)
        let names = StudyItem.slotNames

        Text(names.indices.contains(index) ? names[index] : "")
            .font(.body.weight(.heavy))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(Theme.slotForeground[safe])
            .padding(.vertical, 4)
            .padding(.horizontal, 4)
            .frame(width: Self.width)
            .background(Theme.slotBackground[safe], in: RoundedRectangle(cornerRadius: 12))
    }
}

/// One link of a chain: the slot name on the cord, and whatever goes in the slot beside it.
struct SlotRow<Content: View>: View {
    let index: Int
    let isLast: Bool
    @ViewBuilder var content: Content

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack(alignment: .top) {
                if !isLast {
                    // The cord that ties one slot to the next.
                    Rectangle()
                        .fill(Theme.cord)
                        .frame(width: 5)
                        .frame(maxHeight: .infinity)
                }
                SlotBadge(index: index)
            }
            .frame(width: SlotBadge.width)

            content
                .padding(.top, 3)
                .padding(.bottom, isLast ? 0 : 12)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// An answer in Korean, its original term and the reason it follows.
struct AnswerText: View {
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    let text: String
    var original = ""
    var why = ""

    var body: some View {
        let term = order.pair(text, original)

        VStack(alignment: .leading, spacing: 4) {
            Text(term.first)
                .font(.title3.weight(.heavy))
                .foregroundStyle(Theme.ink)
            if let second = term.second {
                Text(second)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Theme.ink)
            }
            if !why.isEmpty {
                Text(why)
                    .font(.body)
                    .foregroundStyle(Theme.dim)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// The five slots of a chain. One is open in full; the rest fold to a line, so the chain always fits the screen.
struct ChainRows: View {
    let item: StudyItem
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    @Binding var focus: Int
    /// Slots still hidden from the learner.
    var isCovered: (Int) -> Bool = { _ in false }
    /// The covered slot the learner is asked about now.
    var pending: Int?
    var marks: [Int: Bool] = [:]
    var showsWhy: (Int) -> Bool = { _ in true }

    var body: some View {
        // Folded slots show as much of their text as the screen has room for.
        ViewThatFits(in: .vertical) {
            rows(foldedLines: nil)
            rows(foldedLines: 2)
            rows(foldedLines: 1)
            rows(foldedLines: 2).dynamicTypeSize(...DynamicTypeSize.large)
            rows(foldedLines: 1).dynamicTypeSize(...DynamicTypeSize.large)
        }
    }

    private func rows(foldedLines: Int?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(item.slots.indices, id: \.self) { index in
                SlotRow(index: index, isLast: index == item.slots.count - 1) {
                    if isCovered(index) {
                        cover(isPending: index == pending)
                    } else if index == focus {
                        AnswerText(text: item.slots[index], original: item.original(at: index),
                                   why: showsWhy(index) ? item.why(at: index) : "")
                    } else {
                        folded(index, lines: foldedLines)
                    }
                }
            }
        }
    }

    private func cover(isPending: Bool) -> some View {
        Text(isPending ? "떠올려 보세요" : "가려짐")
            .font(.body.weight(.semibold))
            .foregroundStyle(isPending ? Theme.ink : Theme.dim)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
            .background(isPending ? Theme.soft : Color.clear, in: RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isPending ? Theme.ink : Theme.line, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            )
    }

    private func folded(_ index: Int, lines: Int?) -> some View {
        Button {
            withAnimation(.snappy) { focus = index }
        } label: {
            HStack(spacing: 8) {
                Text(order.name(item.slots[index], item.original(at: index)))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
                    .lineLimit(lines)
                Spacer(minLength: 0)
                if let mark = marks[index] {
                    Image(systemName: mark ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(mark ? Theme.slotBackground[4] : Theme.boxFill)
                        .accessibilityLabel(mark ? "떠올렸어요" : "틀렸어요")
                }
                Image(systemName: "chevron.down")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.line)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 30)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Title of an item with its original term underneath and, for a chain, where it sits on the skeleton.
struct ItemTitle: View {
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    let item: StudyItem
    var font = Font.title.weight(.black)
    var showsPlace = true

    var body: some View {
        let term = order.pair(item.title, item.titleEn)

        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(term.first)
                    .font(font)
                    .foregroundStyle(Theme.ink)
                if let second = term.second {
                    Text(second)
                        .font(.title3.weight(.medium))
                        .foregroundStyle(Theme.dim)
                }
            }
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, alignment: .leading)
            if showsPlace, let region = item.region {
                PlaceFigure(item: item, region: region)
            }
        }
    }
}

/// The picture to remember an item by, with its credit. Tapping it opens it large; pinching zooms.
struct ItemPicture: View {
    @Environment(Store.self) private var store
    let item: StudyItem
    @State private var isLarge = false

    var body: some View {
        if let image = store.picture(for: item) {
            VStack(alignment: .leading, spacing: 6) {
                // The picture fits the room it is given instead of pushing its neighbours away.
                Color.clear
                    .overlay { picture(image) }
                    .contentShape(Rectangle())
                    .onTapGesture { isLarge = true }
                    .accessibilityElement()
                    .accessibilityLabel("그림 크게 보기")
                    .accessibilityAddTraits(.isButton)
                credit
            }
            .fullScreenCover(isPresented: $isLarge) {
                LargePicture(image: image, title: item.title, credit: store.pictureCredit(for: item))
            }
        }
    }

    private func picture(_ image: UIImage) -> some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private var credit: some View {
        if let credit = store.pictureCredit(for: item) {
            Text(credit)
                .font(.body)
                .foregroundStyle(Theme.dim)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
        }
    }
}

/// A picture on the whole screen. Pinch to zoom, drag to move, double tap to go back to the whole picture.
private struct LargePicture: View {
    @Environment(\.dismiss) private var dismiss
    let image: UIImage
    let title: String
    let credit: String?
    @State private var scale: CGFloat = 1
    @State private var base: CGFloat = 1
    @State private var offset = CGSize.zero
    @State private var start = CGSize.zero

    var body: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top) {
                Text(title)
                    .font(.title3.weight(.heavy))
                    .lineLimit(2)
                Spacer()
                Button("닫기", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly)
                    .font(.title2.weight(.bold))
            }
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .scaleEffect(scale)
                .offset(offset)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .contentShape(Rectangle())
                .gesture(
                    MagnifyGesture()
                        .onChanged { scale = min(max(base * $0.magnification, 1), 5) }
                        .onEnded { _ in
                            base = scale
                            if scale == 1 { reset() }
                        }
                        .simultaneously(with: DragGesture()
                            .onChanged { value in
                                guard scale > 1 else { return }
                                offset = CGSize(width: start.width + value.translation.width,
                                                height: start.height + value.translation.height)
                            }
                            .onEnded { _ in start = offset })
                )
                .onTapGesture(count: 2) {
                    withAnimation(.snappy) {
                        if scale > 1 {
                            reset()
                        } else {
                            scale = 2.5
                            base = 2.5
                        }
                    }
                }
            if let credit {
                Text(credit)
                    .font(.body)
                    .opacity(0.8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .foregroundStyle(.white)
        .padding(16)
        .background(Color.black.ignoresSafeArea())
    }

    private func reset() {
        scale = 1
        base = 1
        offset = .zero
        start = .zero
    }
}

/// Word roots and named signs in an item, one at a time, with the other items that share them.
struct RootsPager: View {
    let links: [Store.RootLink]
    @State private var page = 0

    var body: some View {
        let current = min(page, max(links.count - 1, 0))

        VStack(alignment: .leading, spacing: 10) {
            if links.indices.contains(current) {
                let link = links[current]

                Fitted { VStack(alignment: .leading, spacing: 8) {
                    Text(link.root.term)
                        .font(.title3.weight(.black))
                        .foregroundStyle(Theme.boxFill)
                    Text(link.root.meaning)
                        .font(.body.weight(.bold))
                        .foregroundStyle(Theme.ink)
                    Text(link.root.note)
                        .font(.body)
                        .foregroundStyle(Theme.ink)
                    line("여기서", link.words.joined(separator: ", "))
                    if !link.related.isEmpty {
                        line("같이 외우기", link.related.map(\.title).joined(separator: " · "))
                    }
                } }
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(Theme.soft, in: RoundedRectangle(cornerRadius: 18))
            }
            PageBar(page: current, count: links.count) { page = $0 }
        }
    }

    private func line(_ title: LocalizedStringKey, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.body.weight(.bold))
            Text(text)
                .font(.body)
                .lineLimit(3)
        }
        .foregroundStyle(Theme.dim)
    }
}

/// Previous and next, for content that is paged instead of scrolled.
struct PageBar: View {
    let page: Int
    let count: Int
    let go: (Int) -> Void

    var body: some View {
        if count > 1 {
            HStack(spacing: 8) {
                Button("이전", systemImage: "chevron.left") { go(page - 1) }
                    .disabled(page <= 0)
                Text(verbatim: "\(page + 1) / \(count)")
                    .font(.body.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .fixedSize()
                    .frame(minWidth: 56)
                Button("다음", systemImage: "chevron.right") { go(page + 1) }
                    .disabled(page >= count - 1)
            }
            .labelStyle(.iconOnly)
            .font(.title3.weight(.bold))
            .buttonStyle(.bordered)
            .frame(maxWidth: .infinity)
        }
    }
}

/// A list that shows as many rows as fit and pages through the rest. Swiping sideways turns the page.
struct PagedRows<Item: Identifiable, Row: View>: View {
    let items: [Item]
    /// At the standard text size; rows grow with the text.
    let rowHeight: CGFloat
    var columns = 1
    @ViewBuilder var row: (Item) -> Row
    @State private var page = 0

    @ScaledMetric private var textScale: CGFloat = 1

    private let spacing: CGFloat = 8
    private let barHeight: CGFloat = 52

    var body: some View {
        GeometryReader { geometry in
            let rowHeight = rowHeight * textScale
            let rows = max(1, Int((geometry.size.height - barHeight + spacing) / (rowHeight + spacing)))
            let perPage = rows * columns
            let count = max(1, (items.count + perPage - 1) / perPage)
            let current = min(page, count - 1)
            let shown = Array(items.dropFirst(current * perPage).prefix(perPage))

            VStack(spacing: spacing) {
                Grid(horizontalSpacing: spacing, verticalSpacing: spacing) {
                    ForEach(Array(stride(from: 0, to: shown.count, by: columns)), id: \.self) { start in
                        GridRow {
                            ForEach(shown[start..<min(start + columns, shown.count)]) { item in
                                row(item)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .frame(height: rowHeight)
                            }
                        }
                    }
                }
                Spacer(minLength: 0)
                PageBar(page: current, count: count) { page = $0 }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 30).onEnded { value in
                    guard abs(value.translation.width) > abs(value.translation.height) else { return }
                    let next = current + (value.translation.width < 0 ? 1 : -1)
                    if (0..<count).contains(next) { withAnimation(.snappy) { page = next } }
                }
            )
        }
    }
}

/// A row of choices with full-size text, used in place of a segmented control.
struct Switcher<Value: Hashable>: View {
    let options: [(value: Value, title: String)]
    @Binding var selection: Value
    /// On the dark picture card rather than on the page.
    var isOnStage = false

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.value) { option in
                let isOn = option.value == selection

                Button {
                    withAnimation(.snappy) { selection = option.value }
                } label: {
                    Text(option.title)
                        .font(.body.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(isOn ? Theme.onAction : (isOnStage ? Theme.bone : Theme.ink))
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(isOn ? Theme.action : Color.clear, in: RoundedRectangle(cornerRadius: 11))
                        .contentShape(RoundedRectangle(cornerRadius: 11))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? [.isSelected] : [])
            }
        }
        .padding(4)
        .background(isOnStage ? Color.white.opacity(0.1) : Theme.soft, in: RoundedRectangle(cornerRadius: 14))
    }
}
