import LeeoKit
import SwiftUI

/// Full-screen study session.
struct SessionView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let itemIDs: [String]
    @State private var session: StudySession?

    var body: some View {
        NavigationStack {
            Group {
                if let session {
                    SessionContent(session: session) { dismiss() }
                } else {
                    Theme.background
                }
            }
            .background(Theme.background)
        }
        .onAppear {
            if session == nil {
                session = StudySession(store: store, itemIDs: itemIDs)
            }
        }
    }
}

private struct SessionContent: View {
    @Environment(Store.self) private var store
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    let session: StudySession
    let close: () -> Void

    var body: some View {
        Group {
            if session.isFinished {
                summary
            } else if let step = session.current, let item = session.currentItem {
                VStack(spacing: 12) {
                    ProgressView(value: session.fraction)
                        .tint(Theme.action)
                        .accessibilityLabel("진행")
                    if step.isLearning {
                        StageBar(step: step) { stage in
                            withAnimation(.snappy) { session.goBack(to: stage) }
                        }
                    }
                    card(step: step, item: item)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .id("\(step.id) \(step.stage.rawValue)")
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                    bottomBar(step: step, item: item)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
                .background { keyboardShortcuts }
                .navigationTitle(step.isRetry ? "틀린 것 다시" : (step.stages.count > 1 ? "새로 외우기" : "복습"))
                .sensoryFeedback(.selection, trigger: step.revealed)
                .sensoryFeedback(trigger: step.marks) { _, marks in
                    marks.isEmpty ? nil : .impact(weight: .light)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("닫기", systemImage: "xmark", action: close)
            }
        }
        .sensoryFeedback(.success, trigger: session.isFinished) { _, finished in finished }
        .onChange(of: session.isFinished) { _, finished in
            guard finished else { return }
            LeeoAnalyticsCenter.track(.coreAction("session"))
            LeeoEngagement.shared.registerSignificantEvent()
        }
    }

    // MARK: - Bottom bar

    /// One place for every action, so the thumb never has to hunt: read on, check, grade, next.
    @ViewBuilder
    private func bottomBar(step: StudyStep, item: StudyItem) -> some View {
        if step.isLearning {
            primary(learningTitle(step)) { session.advance() }
        } else if let pending = step.pending {
            if step.revealed.contains(pending) {
                HStack(spacing: 10) {
                    Button {
                        withAnimation(.snappy) { session.markNext(recalled: false) }
                    } label: {
                        Label("틀렸어요", systemImage: "xmark").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle(fill: Theme.slotBackground[1], text: .white))
                    Button {
                        withAnimation(.snappy) { session.markNext(recalled: true) }
                    } label: {
                        Label("떠올렸어요", systemImage: "checkmark").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle(fill: Theme.slotBackground[4], text: .white))
                }
            } else {
                primary("떠올린 뒤 확인") { session.revealNext() }
            }
        } else {
            primary("다음") { session.advance() }
        }
    }

    private func learningTitle(_ step: StudyStep) -> LocalizedStringKey {
        if step.nextReading != nil { return "다음 칸" }
        switch step.nextStage {
        case .meaning: return "뜻 보기"
        case .picture: return "그림 보기"
        case .relation: return "관계 보기"
        default: return session.hasMoreAhead ? "다 봤어요" : "가리고 맞혀보기"
        }
    }

    private func primary(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button {
            // Slow enough for the eye to follow the picture from one step to the next.
            withAnimation(.smooth(duration: 0.6)) { action() }
        } label: {
            Text(title).frame(maxWidth: .infinity)
        }
        .buttonStyle(PrimaryButtonStyle())
        .keyboardShortcut(.defaultAction)
    }

    /// Hardware keyboard: space does the main action, 1 and 2 grade.
    private var keyboardShortcuts: some View {
        Group {
            Button("확인") {
                withAnimation(.snappy) {
                    if let step = session.current, let pending = step.pending, !step.revealed.contains(pending) {
                        session.revealNext()
                    } else {
                        session.advance()
                    }
                }
            }
            .keyboardShortcut(.space, modifiers: [])
            Button("틀렸어요") { withAnimation(.snappy) { session.markNext(recalled: false) } }
                .keyboardShortcut("1", modifiers: [])
            Button("떠올렸어요") { withAnimation(.snappy) { session.markNext(recalled: true) } }
                .keyboardShortcut("2", modifiers: [])
        }
        .opacity(0)
        .accessibilityHidden(true)
    }

    // MARK: - Card

    @ViewBuilder
    private func card(step: StudyStep, item: StudyItem) -> some View {
        switch step.stage {
        case .word: opening(item)
        case .meaning, .quiz: answers(step: step, item: item)
        case .picture:
            staged(item) {
                if store.hasPicture(item) {
                    ItemPicture(item: item)
                } else if let scene = store.scenes[item.id] {
                    VStack(spacing: 0) {
                        ChainStage(item: item, scene: scene, step: 2, hasLeader: true)
                        PlaceName(item: item, slot: 2, showsTitle: false)
                            .padding(12)
                            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.pin, lineWidth: 2.5))
                    }
                    .foregroundStyle(Theme.bone)
                    .padding(12)
                    .background(Theme.stage, in: RoundedRectangle(cornerRadius: 24))
                } else if let region = item.region {
                    VStack(spacing: 12) {
                        SkeletonView(focus: region.zoomRect, lit: region, pin: item.pinPoint)
                        PlaceName(item: item)
                    }
                    .foregroundStyle(Theme.bone)
                    .padding(16)
                    .background(Theme.mapRed, in: RoundedRectangle(cornerRadius: 24))
                }
            }
        case .relation:
            let relations = store.relations(for: item)
            staged(item) {
                if relations.isEmpty {
                    RootsPager(links: store.rootLinks(for: item))
                } else {
                    RelationPager(relations: relations, current: item.id)
                }
            }
        }
    }

    /// The name or the question alone, so the learner guesses before reading.
    private func opening(_ item: StudyItem) -> some View {
        let term = order.pair(item.title, item.titleEn)

        return VStack(alignment: .leading, spacing: 12) {
            Spacer()
            Text(item.groupTitle)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.dim)
            Text(term.first)
                .font(.largeTitle.weight(.black))
                .foregroundStyle(Theme.ink)
            if let second = term.second {
                Text(second)
                    .font(.title2.weight(.medium))
                    .foregroundStyle(Theme.dim)
            }
            Text(item.kind == .chain ? "몸 어디에서, 왜 생기고, 무엇부터 할까요? 먼저 짐작해 보세요." : "답을 먼저 짐작해 보세요.")
                .font(.title3)
                .foregroundStyle(Theme.ink)
                .padding(.top, 12)
            Spacer()
            Spacer()
        }
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// A one-line title above something that needs the room.
    private func staged<Content: View>(_ item: StudyItem, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(order.name(item.title, item.titleEn))
                .font(.title3.weight(.black))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            content()
        }
    }

    private func answers(step: StudyStep, item: StudyItem) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            let scene = step.isLearning ? store.scenes[item.id] : nil

            ItemTitle(item: item, showsPlace: scene == nil)
            if item.kind == .card {
                flashcard(step: step, item: item)
            } else if let scene {
                ChainJourney(item: item, scene: scene, focus: Binding(get: { step.focus }, set: { session.focus($0) }))
            } else {
                ChainRows(
                    item: item,
                    focus: Binding(get: { step.focus }, set: { session.focus($0) }),
                    isCovered: { step.isCovered($0) },
                    pending: step.pending,
                    marks: step.marks,
                    // Reasons for slots that were never hidden wait until every answer is out, so they give nothing away.
                    showsWhy: { step.isLearning || step.hidden.contains($0) || $0 == 0 || step.allRevealed }
                )
            }
        }
    }

    @ViewBuilder
    private func flashcard(step: StudyStep, item: StudyItem) -> some View {
        if step.isCovered(0) {
            Text("답을 떠올려 보세요")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.dim)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.soft, in: RoundedRectangle(cornerRadius: 20))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Theme.line, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                )
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Fitted { AnswerText(text: item.slots.first ?? "", original: item.original(at: 0), why: item.why(at: 0)) }
                if let mark = step.marks[0] {
                    Label(mark ? "떠올렸어요" : "틀렸어요", systemImage: mark ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.body.weight(.bold))
                        .foregroundStyle(mark ? Theme.slotBackground[4] : Theme.boxFill)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.soft, in: RoundedRectangle(cornerRadius: 20))
        }
    }

    // MARK: - Summary

    private var summary: some View {
        let total = session.recalledCount + session.missedCount
        let tomorrow = store.reviewCount(onDayOffset: 1)

        return VStack(alignment: .leading, spacing: 14) {
            Spacer()
            Image(systemName: session.missedCount > 0 ? "arrow.triangle.2.circlepath.circle.fill" : "checkmark.seal.fill")
                .font(.system(size: 64))
                .foregroundStyle(Theme.action)
                .accessibilityHidden(true)
            Text("\(total)칸 중 \(session.recalledCount)칸을 떠올렸어요")
                .font(.largeTitle.weight(.black))
                .foregroundStyle(Theme.ink)
            Text(session.missedCount > 0 ? "틀린 칸은 내일 다시 나옵니다." : "맞힌 항목은 간격을 늘려 다시 나옵니다.")
                .font(.body)
                .foregroundStyle(Theme.ink)
            Text("내일 복습은 \(tomorrow)개입니다.")
                .font(.body)
                .foregroundStyle(Theme.dim)
            HStack(spacing: 10) {
                Button(action: close) {
                    Text("마치기").frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
            .padding(.top, 10)
            Spacer()
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: 560, maxHeight: .infinity, alignment: .leading)
        .frame(maxWidth: .infinity)
    }
}

/// Where the item stands on its way to the quiz. A stage already seen can be opened again.
private struct StageBar: View {
    let step: StudyStep
    let goBack: (StudyStage) -> Void

    var body: some View {
        let now = step.stages.firstIndex(of: step.stage) ?? 0

        HStack(spacing: 6) {
            ForEach(Array(step.stages.enumerated()), id: \.element) { index, stage in
                Button {
                    goBack(stage)
                } label: {
                    Text(stage.title)
                        .font(.body.weight(index == now ? .heavy : .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(index == now ? Theme.onAction : (index < now ? Theme.ink : Theme.dim))
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .background(index == now ? Theme.action : (index < now ? Theme.soft : Color.clear), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                // Not `disabled`, which would fade the stage the learner is on.
                .allowsHitTesting(index < now)
                .accessibilityAddTraits(index == now ? [.isSelected] : [])
            }
        }
    }
}
