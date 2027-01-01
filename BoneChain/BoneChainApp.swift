import LeeoKit
import SwiftUI

@main
struct BoneChainApp: App {
    @State private var store: Store
    @State private var router = Router()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // First, so a scheduled restore finishes before the progress is read.
        LeeoKit.bootstrap(BoneChainSpec.self)
        _store = State(initialValue: Store())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(router)
                .tint(Theme.action)
                .leeoCelebrations(appName: BoneChainSpec.displayName)
                .leeoSatisfactionCheck(BoneChainSpec.self)
                .leeoFeedbackReplyNotice(BoneChainSpec.self)
        }
        .onChange(of: scenePhase) { _, phase in
            // Due counts depend on the calendar day, so refresh it when the app comes back.
            if phase == .active { store.refreshDay() }
        }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        @Bindable var router = router

        HomeView()
        .fullScreenCover(item: $router.session) { request in
            SessionView(itemIDs: request.itemIDs)
                .environment(store)
                .tint(Theme.action)
        }
        .sheet(item: $router.editor) { request in
            ChainEditorView(request: request)
                .environment(store)
                .tint(Theme.action)
        }
        #if DEBUG
        .task {
            // `-demoSession YES` opens a session straight away, for screenshots.
            if UserDefaults.standard.bool(forKey: "demoSession") {
                // `-demoStudy c2` chooses the item.
                router.study([UserDefaults.standard.string(forKey: "demoStudy") ?? "c2"])
            }
        }
        #endif
    }
}
