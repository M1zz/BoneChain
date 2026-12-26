import SwiftUI

/// The cards of one subject. The learner ticks the ones to learn, then starts.
struct DeckView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    let subject: Subject
    /// The part being shown, where a subject has several.
    @State private var deck: CardDeck?
    @State private var chosen: Set<String> = []

    var body: some View {
        let decks = subject.decks.filter { store.isOn($0) }
        let shown = deck ?? decks.first ?? subject.decks[0]
        let cards = store.cards(in: shown)
        let isAllChosen = cards.allSatisfy { chosen.contains($0.id) }

        VStack(spacing: 10) {
            if decks.count > 1 {
                Switcher(options: decks.map { ($0, $0.title) }, selection: Binding(get: { shown }, set: { deck = $0 }))
            }
            PagedRows(items: cards, rowHeight: 92) { card in
                row(card)
            }
            // Each part starts from its first page.
            .id(shown)
            Button {
                // Cards may be chosen from several parts at once.
                router.study(decks.flatMap { store.cards(in: $0) }.map(\.id).filter { chosen.contains($0) })
            } label: {
                Text(chosen.isEmpty ? String(localized: "외울 카드를 고르세요") : String(localized: "고른 \(chosen.count)개 외우기"))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(chosen.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .background(Theme.background)
        .navigationTitle(subject.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(isAllChosen ? "모두 빼기" : "모두 고르기") {
                    let ids = cards.map(\.id)
                    if isAllChosen { chosen.subtract(ids) } else { chosen.formUnion(ids) }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: chosen)
        // What was just studied is no longer waiting to be chosen.
        .onChange(of: router.session == nil) { _, isClosed in
            if isClosed { chosen = [] }
        }
    }

    private func row(_ card: StudyItem) -> some View {
        let isOn = chosen.contains(card.id)
        let term = order.pair(card.title, card.titleEn)

        return Button {
            if isOn { chosen.remove(card.id) } else { chosen.insert(card.id) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isOn ? Theme.action : Theme.dim)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    // The Korean is the question in full, which the learner chooses by, so it may take two lines.
                    Text(term.first)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                        .lineLimit(2)
                    if let second = term.second {
                        Text(second)
                            .font(.body)
                            .foregroundStyle(Theme.dim)
                            .lineLimit(order == .original ? 2 : 1)
                    }
                }
                .multilineTextAlignment(.leading)
                .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if store.isStarted(card) {
                    BoxDots(box: store.review(for: card)?.box ?? 0)
                }
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.soft, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(isOn ? Theme.action : Color.clear, lineWidth: 2))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}
