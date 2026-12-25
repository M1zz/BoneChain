import SwiftUI

/// The cards of one subject. The learner ticks the ones to learn, then starts.
struct DeckView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @AppStorage(Preference.showsOriginal) private var showsOriginal = true
    let deck: CardDeck
    @State private var chosen: Set<String> = []

    var body: some View {
        let cards = store.cards(in: deck)

        VStack(spacing: 10) {
            PagedRows(items: cards, rowHeight: 92) { card in
                row(card)
            }
            Button {
                router.study(cards.map(\.id).filter { chosen.contains($0) })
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
        .navigationTitle(deck.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(chosen.count == cards.count ? "모두 빼기" : "모두 고르기") {
                    chosen = chosen.count == cards.count ? [] : Set(cards.map(\.id))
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

        return Button {
            if isOn { chosen.remove(card.id) } else { chosen.insert(card.id) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isOn ? Theme.action : Theme.dim)
                    .accessibilityHidden(true)
                // The question in full: it is what the learner chooses by.
                VStack(alignment: .leading, spacing: 2) {
                    Text(card.title)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                        .lineLimit(2)
                    if showsOriginal, let original = card.titleEn {
                        Text(original)
                            .font(.body)
                            .foregroundStyle(Theme.dim)
                            .lineLimit(1)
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
