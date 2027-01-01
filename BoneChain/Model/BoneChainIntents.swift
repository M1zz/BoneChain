import AppIntents

/// "오늘 복습 몇 개야?"에 앱을 열지 않고 답한다.
struct ReviewsDueIntent: AppIntent {
    static let title: LocalizedStringResource = "Reviews Due Today"
    static let description = IntentDescription("Tells how many items are due for review today.")

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        let count = Store().dueCount
        return .result(value: count, dialog: count == 0 ? "Nothing to review today." : "Items to review today: \(count)")
    }
}

struct BoneChainShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ReviewsDueIntent(),
            phrases: ["What should I review today in \(.applicationName)"],
            shortTitle: "Reviews Due Today",
            systemImageName: "checklist"
        )
    }
}
