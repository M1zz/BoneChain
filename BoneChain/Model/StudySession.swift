import Foundation
import Observation

/// The order something is learned in: meet it, understand it, see it, tie it to others, then recall it.
enum StudyStage: String {
    case word, meaning, picture, relation, quiz

    var title: String {
        switch self {
        case .word: return String(localized: "상황")
        case .meaning: return String(localized: "뜻")
        case .picture: return String(localized: "그림")
        case .relation: return String(localized: "관계")
        case .quiz: return String(localized: "퀴즈")
        }
    }
}

/// One item in a session: the stage it is at and which of its slots are covered.
struct StudyStep: Identifiable {
    let id = UUID()
    let itemID: String
    /// New items go through every stage. Reviews start at the quiz.
    let stages: [StudyStage]
    var stage: StudyStage
    /// The slots read one by one in the meaning stage.
    let reading: [Int]
    var hidden: [Int]
    var revealed: Set<Int> = []
    /// Slot index → whether the learner recalled it.
    var marks: [Int: Bool] = [:]
    var isRetry: Bool
    /// The slot shown in full. The others are folded to one line.
    var focus: Int

    var isLearning: Bool { stage != .quiz }
    var nextStage: StudyStage? { stages.firstIndex(of: stage).flatMap { stages.indices.contains($0 + 1) ? stages[$0 + 1] : nil } }
    var nextReading: Int? { stage == .meaning ? reading.first { $0 > focus } : nil }

    /// The next hidden slot that still needs an answer.
    var pending: Int? { isLearning ? nil : hidden.first { marks[$0] == nil } }
    var isComplete: Bool { !isLearning && pending == nil }
    var allRevealed: Bool { hidden.allSatisfy { revealed.contains($0) } }

    func isCovered(_ slot: Int) -> Bool {
        !isLearning && hidden.contains(slot) && !revealed.contains(slot)
    }
}

@Observable
final class StudySession {
    @ObservationIgnored private let store: Store
    private(set) var steps: [StudyStep] = []
    private(set) var index = 0
    /// How many items went through their learning stages, out of how many that have them.
    private var learned = 0
    private var learning = 0
    private(set) var recalledCount = 0
    private(set) var missedCount = 0

    init(store: Store, itemIDs: [String]) {
        self.store = store
        restart(with: itemIDs)
    }

    func restart(with itemIDs: [String]) {
        steps = itemIDs.compactMap { id -> StudyStep? in
            guard let item = store.item(id: id) else { return nil }
            let isNew = !store.isStarted(item)
            let hidden = store.hiddenSlots(for: item)
            let stages = isNew ? store.stages(for: item) : [.quiz]
            return StudyStep(itemID: id, stages: stages, stage: stages[0], reading: Array(item.slots.indices),
                             hidden: hidden, isRetry: false, focus: isNew ? 0 : (hidden.first ?? 0))
        }
        index = 0
        learned = 0
        learning = steps.filter(\.isLearning).count
        recalledCount = 0
        missedCount = 0
        #if DEBUG
        // `-demoStage relation` starts the first item at that stage, for screenshots.
        if let raw = UserDefaults.standard.string(forKey: "demoStage"), let stage = StudyStage(rawValue: raw),
           steps.first?.stages.contains(stage) == true {
            steps[0].stage = stage
        }
        #endif
    }

    var isFinished: Bool { index >= steps.count }
    var current: StudyStep? { steps.indices.contains(index) ? steps[index] : nil }
    var currentItem: StudyItem? { current.flatMap { store.item(id: $0.itemID) } }
    var fraction: Double { steps.isEmpty ? 0 : Double(index + learned) / Double(steps.count + learning) }

    /// Whether another item comes before this one is asked about.
    var hasMoreAhead: Bool { index + 1 < steps.count }

    /// Goes back to a stage already seen.
    func goBack(to stage: StudyStage) {
        guard let step = current, step.isLearning, let now = step.stages.firstIndex(of: step.stage),
              let target = step.stages.firstIndex(of: stage), target < now else { return }
        steps[index].stage = stage
        steps[index].focus = step.reading.first ?? 0
    }

    /// Unfolds a slot that is not covered.
    func focus(_ slot: Int) {
        guard let step = current, !step.isCovered(slot) else { return }
        steps[index].focus = slot
    }

    /// Uncovers the slot that is waiting for an answer.
    func revealNext() {
        guard let step = current, let slot = step.pending, !step.revealed.contains(slot) else { return }
        steps[index].revealed.insert(slot)
        steps[index].focus = slot
    }

    /// Grades the uncovered slot and moves on to the next hidden one.
    func markNext(recalled: Bool) {
        guard let step = current, let slot = step.pending, step.revealed.contains(slot) else { return }
        steps[index].marks[slot] = recalled
        if let next = steps[index].pending {
            steps[index].focus = next
        }
    }

    /// The main button: the next slot or stage while learning, the next item once everything is graded.
    func advance() {
        guard var step = current else { return }
        if step.isLearning {
            if let slot = step.nextReading {
                steps[index].focus = slot
            } else if let next = step.nextStage, next != .quiz {
                steps[index].stage = next
            } else {
                // Ask after up to two other items, so the answer has to come from memory.
                step.stage = .quiz
                step.focus = step.hidden.first ?? 0
                learned += 1
                steps.remove(at: index)
                steps.insert(step, at: min(index + 2, steps.count))
            }
            return
        }
        guard step.isComplete, let item = currentItem else { return }
        let missed = store.grade(itemID: step.itemID, hidden: step.hidden, marks: step.marks, isRetry: step.isRetry)
        recalledCount += step.hidden.count - missed.count
        missedCount += missed.count
        if let first = missed.first {
            // What was missed is learned again before it is asked again; the second time only its meaning.
            let stages = step.isRetry ? [.meaning, .quiz] : store.stages(for: item).filter { $0 != .word }
            steps.append(StudyStep(itemID: step.itemID, stages: stages, stage: .meaning, reading: missed,
                                   hidden: missed, isRetry: true, focus: first))
            learning += 1
        }
        index += 1
    }
}
