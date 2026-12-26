import SwiftUI

/// A switch for every subject. What is off leaves the lists, the relations, the search and the reviews.
struct SubjectPicker: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let terms = Subject.medicalTerms

        NavigationStack {
            VStack(alignment: .leading, spacing: 8) {
                // The whole subject at once, then its parts.
                toggle(terms.title, decks: terms.decks)
                    .fontWeight(.heavy)
                switches(terms.decks)
                Divider()
                    .padding(.vertical, 4)
                switches(Subject.all.filter { $0 != terms }.flatMap(\.decks))
                Fitted {
                    Text("끈 과목은 목록과 복습에서 빠지고, 기록은 남아 다시 켜면 이어집니다. 병리학을 끄면 몸 지도에서 질환과 증상이 빠집니다.")
                        .font(.body)
                        .foregroundStyle(Theme.dim)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(Theme.background)
            .navigationTitle("공부할 과목")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("모두 켜기") { withAnimation { store.set(CardDeck.allCases, isOn: true) } }
                        .disabled(store.hiddenDecks.isEmpty)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
        .tint(Theme.action)
        .sensoryFeedback(.selection, trigger: store.hiddenDecks)
    }

    private func switches(_ decks: [CardDeck]) -> some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach(Array(stride(from: 0, to: decks.count, by: 2)), id: \.self) { start in
                GridRow {
                    ForEach(decks[start..<min(start + 2, decks.count)]) { toggle($0.title, decks: [$0]) }
                }
            }
        }
    }

    private func toggle(_ title: String, decks: [CardDeck]) -> some View {
        let isOn = decks.contains { store.isOn($0) }
        // The last subject cannot be turned off.
        let isLast = isOn && CardDeck.allCases.allSatisfy { decks.contains($0) || !store.isOn($0) }

        return Toggle(isOn: Binding(get: { isOn }, set: { store.set(decks, isOn: $0) })) {
            Text(title)
                .font(.body)
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .disabled(isLast)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 46)
        .background(Theme.soft, in: RoundedRectangle(cornerRadius: 14))
    }
}
