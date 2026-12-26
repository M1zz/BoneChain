import Foundation
import Observation
import UIKit

/// Holds the built-in content, the learner's own chains and the review schedule.
@Observable
final class Store {
    /// Days until the next review for boxes 1...6.
    static let gaps = [1, 3, 7, 14, 30, 60]

    private(set) var base: [StudyItem]
    @ObservationIgnored let roots: [WordRoot] = Store.bundled("roots")
    @ObservationIgnored let relations: [Relation] = Store.bundled("relations")
    /// How each chain is shown on the body, by item ID.
    @ObservationIgnored let scenes: [String: ChainScene] = {
        let list: [ChainScene] = Store.bundled("scenes")
        return Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
    }()
    /// Regions that can be explored as a map.
    @ObservationIgnored let maps: [RegionMap] = Store.bundled("maps")
    @ObservationIgnored let details: [PlaceDetail] = Store.bundled("details")
    /// Where each muscle and organ drawing sits on the skeleton, by name. The files are `art_<name>.png`.
    @ObservationIgnored let artRects: [String: CGRect] = {
        guard let url = Bundle.main.url(forResource: "arts", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let values = try? JSONDecoder().decode([String: [Double]].self, from: data) else { return [:] }
        return values.mapValues { CGRect(x: $0[0], y: $0[1], width: $0[2], height: $0[3]) }
    }()
    /// Credits of the pictures that ship with the app, by item ID. The files are `pic_<id>.jpg`.
    @ObservationIgnored private let credits: [String: String] = {
        let list: [PictureCredit] = Store.bundled("pictures")
        return Dictionary(list.map { ($0.id, $0.credit) }, uniquingKeysWith: { first, _ in first })
    }()
    private(set) var mine: [StudyItem] = []
    private(set) var reviews: [String: ReviewState] = [:]
    /// Places on the maps the learner has been to.
    private(set) var visited: Set<String> = []
    /// Places the learner knows: marked by hand, or on the way of a chain recalled without a mistake.
    private(set) var known: Set<String> = []
    /// Decks the learner turned off, by raw value. Kept as what is off, so a deck added later starts on.
    private(set) var hiddenDecks: Set<String> = []
    private(set) var today = Day.string()

    @ObservationIgnored private let fileURL: URL?
    /// IDs of the items the learner attached a picture to.
    private(set) var pictured: Set<String> = []
    @ObservationIgnored private var pictureCache: [String: UIImage] = [:]

    private struct Saved: Codable {
        var reviews: [String: ReviewState]
        var mine: [StudyItem]
        /// Absent in files saved before there were maps.
        var visited: Set<String>?
        /// Absent in files saved before places could be marked.
        var known: Set<String>?
        /// Absent in files saved before decks could be turned off.
        var hiddenDecks: Set<String>?
    }

    /// - Parameters:
    ///   - base: Built-in items. Defaults to `content.json` in the app bundle.
    ///   - fileURL: Where progress is stored. Defaults to Application Support.
    init(base: [StudyItem]? = nil, fileURL: URL? = Store.defaultFileURL()) {
        self.fileURL = fileURL
        self.base = base ?? Store.bundledItems()
        if let fileURL,
           let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            reviews = saved.reviews
            mine = saved.mine
            visited = saved.visited ?? []
            hiddenDecks = saved.hiddenDecks ?? []
            known = saved.known ?? Set(saved.reviews.filter { $0.value.missed.isEmpty }.keys.flatMap { places(of: $0) })
        }
        if let folder = pictureFolder,
           let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path) {
            pictured = Set(names.filter { $0.hasSuffix(".jpg") }.map { String($0.dropLast(4)) })
        }
    }

    static func defaultFileURL() -> URL? {
        guard let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("progress.json")
    }

    static func bundledItems() -> [StudyItem] { bundled("content") }

    private static func bundled<Value: Decodable>(_ name: String) -> [Value] {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let values = try? JSONDecoder().decode([Value].self, from: data) else {
            return []
        }
        return values
    }

    private func save() {
        guard let fileURL else { return }
        if let data = try? JSONEncoder().encode(Saved(reviews: reviews, mine: mine, visited: visited, known: known, hiddenDecks: hiddenDecks)) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    // MARK: - Lookup

    var allItems: [StudyItem] { base + mine }

    func item(id: String) -> StudyItem? {
        allItems.first { $0.id == id }
    }

    func chains(in region: BodyRegion) -> [StudyItem] {
        activeItems.filter { $0.region == region }
    }

    func cards(in deck: CardDeck) -> [StudyItem] {
        allItems.filter { $0.deck == deck }
    }

    // MARK: - Decks in use

    func isOn(_ deck: CardDeck) -> Bool { !hiddenDecks.contains(deck.rawValue) }

    /// A built-in chain is about a disease, so it goes with pathology. The learner's own chains always stay.
    func isOn(_ item: StudyItem) -> Bool {
        item.isMine || isOn(item.deck ?? .pathology)
    }

    /// The body is anatomy with the diseases on it, so it stays while either is on.
    var showsBody: Bool { isOn(.anatomy) || isOn(.pathology) }

    /// What the learner chose to study. Reviews of the rest are kept and come back with the deck.
    var activeItems: [StudyItem] { allItems.filter { isOn($0) } }

    /// A relation compares its items, so it shows only when all of them do.
    var activeRelations: [Relation] {
        let ids = Set(activeItems.map(\.id))
        return relations.filter { $0.members.allSatisfy { ids.contains($0.id) } }
    }

    /// Turns decks on or off. The last one stays on, so there is always something to study.
    func set(_ decks: [CardDeck], isOn: Bool) {
        let names = Set(decks.map(\.rawValue))
        let hidden = isOn ? hiddenDecks.subtracting(names) : hiddenDecks.union(names)
        guard CardDeck.allCases.contains(where: { !hidden.contains($0.rawValue) }) else { return }
        hiddenDecks = hidden
        save()
    }

    func review(for item: StudyItem) -> ReviewState? { reviews[item.id] }

    func isStarted(_ item: StudyItem) -> Bool { reviews[item.id] != nil }

    func isDue(_ item: StudyItem) -> Bool {
        guard let review = reviews[item.id] else { return false }
        return review.due <= today
    }

    func hasMissedSlots(_ item: StudyItem) -> Bool {
        !(reviews[item.id]?.missed.isEmpty ?? true)
    }

    var dueCount: Int { activeItems.filter { isDue($0) }.count }

    func refreshDay() {
        let now = Day.string()
        if now != today { today = now }
    }

    /// Items the learner has recalled often enough to reach the longer gaps.
    var masteredCount: Int { reviews.values.filter { $0.box >= 4 }.count }

    func subtitle(for item: StudyItem) -> String {
        var parts = [item.kind == .chain ? (item.slots.first ?? "") : String(localized: "\(item.deck?.title ?? "") 카드")]
        if hasMissedSlots(item) { parts.append(String(localized: "틀린 칸 있음")) }
        if isDue(item) { parts.append(String(localized: "오늘 복습")) }
        return parts.joined(separator: " · ")
    }

    // MARK: - Pictures

    /// Pictures sit next to the progress file, one JPEG per item.
    private var pictureFolder: URL? {
        fileURL?.deletingLastPathComponent().appendingPathComponent("pictures", isDirectory: true)
    }

    private func pictureURL(for id: String) -> URL? {
        pictureFolder?.appendingPathComponent(id + ".jpg")
    }

    func hasPicture(_ item: StudyItem) -> Bool {
        pictured.contains(item.id) || credits[item.id] != nil
    }

    /// The credit to show under a picture. The learner's own picture has none.
    func pictureCredit(for item: StudyItem) -> String? {
        pictured.contains(item.id) ? nil : credits[item.id]
    }

    /// The learner's picture if there is one, otherwise the one that ships with the app.
    func picture(for item: StudyItem) -> UIImage? {
        if let cached = pictureCache[item.id] { return cached }
        let path = pictured.contains(item.id)
            ? pictureURL(for: item.id)?.path
            : Bundle.main.path(forResource: "pic_" + item.id, ofType: "jpg")
        guard let path, let image = UIImage(contentsOfFile: path) else { return nil }
        pictureCache[item.id] = image
        return image
    }

    /// Attaches a picture to an item, scaled down so a library of them stays small. `nil` removes it.
    func setPicture(_ image: UIImage?, for id: String) {
        guard let folder = pictureFolder, let url = pictureURL(for: id) else { return }
        guard let image else {
            try? FileManager.default.removeItem(at: url)
            pictureCache[id] = nil
            pictured.remove(id)
            return
        }
        let longest = max(image.size.width, image.size.height)
        let ratio = min(1, 1600 / max(longest, 1))
        let size = CGSize(width: image.size.width * ratio, height: image.size.height * ratio)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let scaled = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let data = scaled.jpegData(compressionQuality: 0.8) else { return }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        guard (try? data.write(to: url, options: .atomic)) != nil else { return }
        pictureCache[id] = scaled
        pictured.insert(id)
    }

    // MARK: - Forgetting curve

    /// How much of an item is likely still remembered, after Ebbinghaus's forgetting curve.
    struct Recall: Identifiable {
        let item: StudyItem
        /// Estimated share still remembered, 0...1.
        let retention: Double
        /// Days until the planned review. Zero or less means it is time.
        let daysUntilDue: Int
        var id: String { item.id }
    }

    /// Retention the schedule aims to catch an item at. A review falls due when the estimate reaches it.
    static let targetRetention = 0.8

    /// Estimated retention of a started item; nil before its first review.
    ///
    /// Memory decays exponentially with the time since the last review, and each successful review
    /// stretches the curve. The interval of the item's box is taken as the time it takes to fall to
    /// `targetRetention`, so retention = target ^ (elapsed / interval).
    func recall(for item: StudyItem) -> Recall? {
        guard let review = reviews[item.id] else { return nil }
        let interval = review.missed.isEmpty ? Store.gaps[max(0, min(review.box, Store.gaps.count) - 1)] : 1
        let daysUntilDue = Day.distance(from: today, to: review.due)
        let elapsed = max(0, interval - daysUntilDue)
        let retention = pow(Store.targetRetention, Double(elapsed) / Double(interval))
        return Recall(item: item, retention: retention, daysUntilDue: daysUntilDue)
    }

    // MARK: - Maps

    func visit(_ spot: RegionMap.Spot) {
        if visited.insert(spot.id).inserted { save() }
    }

    /// How brightly a place is lit, 0...1: dark until visited, half lit once seen, full once a chain through it
    /// was recalled. It darkens again as that chain is forgotten.
    func brightness(of spot: RegionMap.Spot, in map: RegionMap) -> Double {
        let recalled = map.routes.filter { $0.value.contains(spot.id) }.keys.compactMap { id -> Double? in
            guard let item = item(id: id), let recall = recall(for: item) else { return nil }
            if hasMissedSlots(item) { return 0.5 }
            // Full right after a recall, half when the review falls due.
            return min(1, max(0.3, (recall.retention - 0.6) / 0.4))
        }
        return recalled.max() ?? (known.contains(spot.id) ? 1 : visited.contains(spot.id) ? 0.5 : 0)
    }

    func state(of spot: RegionMap.Spot, in map: RegionMap) -> PlaceState {
        known.contains(spot.id) ? .known : (brightness(of: spot, in: map) > 0 ? .seen : .unseen)
    }

    /// What a close-up of a place can show: its structure, how it works, and what goes wrong there.
    /// Only places that have cards of their own are taken this far; the rest show their structure alone.
    func layers(of spot: RegionMap.Spot) -> [PlaceLayer] {
        let cards = base.filter { $0.places?.contains(spot.id) ?? false }
        guard !cards.isEmpty else { return [PlaceLayer(deck: .anatomy, items: [])] }
        let layers = [
            PlaceLayer(deck: .anatomy, items: []),
            PlaceLayer(deck: .physiology, items: cards.filter { $0.deck == .physiology }),
            // The diseases that start here come before the general ones.
            PlaceLayer(deck: .pathology, items: spot.items.compactMap { item(id: $0) } + cards.filter { $0.deck == .pathology }),
        ].filter { isOn($0.deck) && ($0.deck == .anatomy || !$0.items.isEmpty) }
        return layers.isEmpty ? [PlaceLayer(deck: .anatomy, items: [])] : layers
    }

    /// The places a chain leads through.
    private func places(of itemID: String) -> [String] {
        maps.lazy.compactMap { $0.routes[itemID] }.first ?? []
    }

    func toggleKnown(_ spot: RegionMap.Spot) {
        if known.remove(spot.id) == nil { known.insert(spot.id) }
        save()
    }

    // MARK: - Marking an item

    /// Memorized for now: recalled without a mistake and not yet due again.
    func isKnown(_ item: StudyItem) -> Bool {
        isStarted(item) && !isDue(item) && !hasMissedSlots(item)
    }

    /// Marking counts as a review recalled in full, so the item still comes back before it is forgotten.
    /// Taking the mark away makes it due today, or new again if the mark was all there was.
    func toggleKnown(_ item: StudyItem) {
        if !isKnown(item) {
            grade(itemID: item.id, hidden: [], marks: [:], isRetry: false)
            // `grade` leaves an item alone while its review is still ahead; the mark clears what was missed.
            reviews[item.id]?.missed = []
            known.formUnion(places(of: item.id))
        } else {
            if let review = reviews[item.id], review.box > 1 {
                reviews[item.id]?.due = today
            } else {
                reviews[item.id] = nil
            }
            known.subtract(places(of: item.id))
        }
        save()
    }

    // MARK: - Word roots

    /// One root found in an item: the item's own words built on it, and other items that share it.
    struct RootLink: Identifiable {
        let root: WordRoot
        let words: [String]
        let related: [StudyItem]
        var id: String { root.id }
    }

    func rootLinks(for item: StudyItem) -> [RootLink] {
        let own = item.originalWords
        let others = activeItems.filter { $0.id != item.id }.map { ($0, $0.originalWords) }
        return roots.compactMap { root in
            let words = root.words(in: own)
            guard !words.isEmpty else { return nil }
            let related = others.filter { !root.words(in: $0.1).isEmpty }.map { $0.0 }
            return RootLink(root: root, words: words, related: related)
        }
    }

    func relations(for item: StudyItem) -> [Relation] {
        activeRelations.filter { $0.members.contains { $0.id == item.id } }
    }

    // MARK: - Sessions

    /// The stages that have something to show for this item.
    func stages(for item: StudyItem) -> [StudyStage] {
        var stages: [StudyStage] = [.word, .meaning]
        if hasPicture(item) || item.region != nil { stages.append(.picture) }
        if !relations(for: item).isEmpty || !rootLinks(for: item).isEmpty { stages.append(.relation) }
        return stages + [.quiz]
    }

    /// The reviews that are due, oldest first, up to what one sitting can take.
    func dueSession() -> [String] {
        activeItems.filter { isDue($0) }
            .sorted { (reviews[$0.id]?.due ?? "") < (reviews[$1.id]?.due ?? "") }
            .prefix(20)
            .shuffled()
            .map(\.id)
    }

    /// Slots to cover for this review. More are hidden as the item gets familiar.
    func hiddenSlots(for item: StudyItem) -> [Int] {
        guard item.kind == .chain else { return [0] }
        let review = reviews[item.id]
        let target: Int
        if let review {
            target = review.box <= 1 ? 3 : 4
        } else {
            target = 2
        }
        var hidden = Set(review?.missed ?? [])
        for slot in [1, 2, 3, 4].shuffled() where hidden.count < target {
            hidden.insert(slot)
        }
        return hidden.sorted()
    }

    /// Records the result of one card and returns the slots to retry in the same session.
    @discardableResult
    func grade(itemID: String, hidden: [Int], marks: [Int: Bool], isRetry: Bool) -> [Int] {
        let missed = hidden.filter { marks[$0] == false }
        // A same-day retry never changes the schedule.
        if isRetry { return missed }
        let old = reviews[itemID]
        // Reviewing early and getting it right keeps the planned date.
        if let old, old.due > today, missed.isEmpty { return missed }

        let box: Int
        if missed.isEmpty {
            box = min(6, (old?.box ?? 0) + 1)
        } else {
            box = max(1, (old?.box ?? 1) - 1)
        }
        let gap = missed.isEmpty ? Store.gaps[box - 1] : 1
        reviews[itemID] = ReviewState(box: box, due: Day.string(offset: gap), missed: missed)
        if missed.isEmpty { known.formUnion(places(of: itemID)) } else { known.subtract(places(of: itemID)) }
        save()
        return missed
    }

    func reviewCount(onDayOffset offset: Int) -> Int {
        let day = Day.string(offset: offset)
        return activeItems.filter { reviews[$0.id]?.due == day }.count
    }

    // MARK: - Own chains

    func saveMine(_ item: StudyItem) {
        if let index = mine.firstIndex(where: { $0.id == item.id }) {
            mine[index] = item
        } else {
            mine.append(item)
        }
        save()
    }

    func deleteMine(id: String) {
        mine.removeAll { $0.id == id }
        reviews[id] = nil
        setPicture(nil, for: id)
        save()
    }

    func resetReviews() {
        reviews = [:]
        visited = []
        known = []
        save()
    }
}
