import Foundation

/// Body regions shown on the skeleton map. Raw values match `group` in content.json.
enum BodyRegion: String, CaseIterable, Identifiable, Codable {
    case head = "h", chest = "c", abdomen = "a", pelvis = "p", arm = "r", leg = "l"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .head: return String(localized: "머리·목")
        case .chest: return String(localized: "흉부")
        case .abdomen: return String(localized: "복부")
        case .pelvis: return String(localized: "골반")
        case .arm: return String(localized: "팔")
        case .leg: return String(localized: "다리")
        }
    }

    var imageName: String { "region_" + rawValue }
}


/// Flashcard decks for everything that does not hang on a bone. Raw values match `group` in content.json.
enum CardDeck: String, CaseIterable, Identifiable, Codable {
    case fundamentals = "fn", adult = "ad", maternity = "mt", pediatric = "pd"
    case psychiatric = "ps", community = "cm", management = "mg", pharmacology = "ph"
    case numbers = "n", pairs = "d", order = "s"
    case anatomy = "an", physiology = "py", pathology = "pt", terms = "t"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fundamentals: return String(localized: "기본간호")
        case .adult: return String(localized: "성인간호")
        case .maternity: return String(localized: "모성간호")
        case .pediatric: return String(localized: "아동간호")
        case .psychiatric: return String(localized: "정신간호")
        case .community: return String(localized: "지역사회")
        case .management: return String(localized: "간호관리")
        case .pharmacology: return String(localized: "약물")
        case .numbers: return String(localized: "숫자")
        case .pairs: return String(localized: "구분")
        case .order: return String(localized: "순서")
        case .anatomy: return String(localized: "해부학")
        case .physiology: return String(localized: "생리학")
        case .pathology: return String(localized: "병리학")
        case .terms: return String(localized: "어근·약어")
        }
    }

    var subtitle: String {
        switch self {
        case .fundamentals: return String(localized: "주사, 투약, 감염관리")
        case .adult: return String(localized: "질환별 핵심")
        case .maternity: return String(localized: "임신, 분만, 산후")
        case .pediatric: return String(localized: "발달과 소아 질환")
        case .psychiatric: return String(localized: "의사소통과 정신약물")
        case .community: return String(localized: "예방, 역학, 보건교육")
        case .management: return String(localized: "관리, 안전, 윤리")
        case .pharmacology: return String(localized: "해독제와 부작용")
        case .numbers: return String(localized: "정상범위와 이상 증상")
        case .pairs: return String(localized: "헷갈리는 짝을 나란히")
        case .order: return String(localized: "먼저 할 일과 나중 할 일")
        case .anatomy: return String(localized: "몸의 구조와 이름")
        case .physiology: return String(localized: "몸이 일하는 방식")
        case .pathology: return String(localized: "병이 생기는 과정")
        case .terms: return String(localized: "어근과 약어")
        }
    }
}

/// A tile on the subjects page: one deck, or the decks that are taught together under one name.
struct Subject: Identifiable, Hashable {
    let decks: [CardDeck]

    var id: CardDeck { decks[0] }
    var title: String { self == .medicalTerms ? String(localized: "의학용어") : decks[0].title }

    /// In the order they are taught.
    static let medicalTerms = Subject(decks: [.anatomy, .physiology, .pathology, .terms])
    /// Medical terms come first, because everything else is built on them.
    static let all = [medicalTerms] + CardDeck.allCases.filter { !medicalTerms.decks.contains($0) }.map { Subject(decks: [$0]) }
}

/// A chain (bone → muscle → organ → symptom → care) or a single flashcard.
struct StudyItem: Identifiable, Hashable, Codable {
    enum Kind: String, Codable {
        case chain, card
    }

    static var slotNames: [String] {
        [String(localized: "뼈"), String(localized: "근육"), String(localized: "장기·신경"), String(localized: "증상"), String(localized: "간호")]
    }
    static let slotCount = 5

    var id: String
    var kind: Kind
    /// `BodyRegion.rawValue` for chains, `CardDeck.rawValue` for cards.
    var group: String
    /// Chain: condition name. Card: the question.
    var title: String
    /// Chain: five slots in `slotNames` order. Card: one answer.
    var slots: [String]
    /// Why each slot follows from the previous one. Same count as `slots`; the first is empty for chains.
    var whys: [String]
    var isMine: Bool
    /// The title and slots as the original medical terms (English). Absent where the Korean already carries them.
    var titleEn: String?
    var slotsEn: [String]?
    /// Where the chain's bone sits on the skeleton drawing, as [x, y] in the drawing's own coordinates.
    var pin: [Double]?
    /// Places on the maps a card is about, by `RegionMap.Spot` ID.
    var places: [String]?

    var region: BodyRegion? { kind == .chain ? BodyRegion(rawValue: group) : nil }
    var deck: CardDeck? { kind == .card ? CardDeck(rawValue: group) : nil }

    var pinPoint: CGPoint? {
        guard let pin, pin.count == 2 else { return nil }
        return CGPoint(x: pin[0], y: pin[1])
    }

    func why(at index: Int) -> String {
        whys.indices.contains(index) ? whys[index] : ""
    }

    func original(at index: Int) -> String {
        guard let slotsEn, slotsEn.indices.contains(index) else { return "" }
        return slotsEn[index]
    }

    var groupTitle: String { region?.title ?? deck?.title ?? "" }

    /// Lowercased words of the original terms, which word roots are matched against.
    var originalWords: [String] {
        let text = ([titleEn ?? title] + (slotsEn ?? slots)).joined(separator: " ").lowercased()
        return text.split { !("a"..."z").contains($0) }.map(String.init)
    }

    var searchText: String {
        ([title, titleEn ?? ""] + slots + (slotsEn ?? []) + whys).joined(separator: " ").lowercased()
    }
}

/// A word root, or a named sign, that several terms share. Knowing it ties those terms together.
struct WordRoot: Identifiable, Hashable, Codable {
    var id: String
    /// The root as written, such as "cost(o)-".
    var term: String
    var meaning: String
    /// Where it comes from and how the Korean and the original terms line up.
    var note: String
    /// Lowercased fragments that mark a word as built on this root. A leading "^" means the word must start with it.
    var match: [String]

    /// The words among `words` that are built on this root, in order and without repeats.
    func words(in words: [String]) -> [String] {
        var found: [String] = []
        for word in words where !found.contains(word) {
            let hit = match.contains { pattern in
                pattern.hasPrefix("^") ? word.hasPrefix(pattern.dropFirst()) : word.contains(pattern)
            }
            if hit { found.append(word) }
        }
        return found
    }
}

/// Items that make sense together: one shared reason, and what sets each item apart.
struct Relation: Identifiable, Decodable {
    enum Kind: String, Decodable, CaseIterable {
        case cause, symptom, place, care, compare
    }

    struct Member: Identifiable, Decodable {
        let id: String
        let note: String
        /// SF Symbol for an item that has neither a picture nor a place on the body.
        let symbol: String?
    }

    let id: String
    let kind: Kind
    let title: String
    let titleEn: String
    let why: String
    let members: [Member]
}

/// Spaced-repetition state of one item.
struct ReviewState: Codable, Equatable {
    /// Leitner box, 1...6.
    var box: Int
    /// Next review day as "yyyy-MM-dd" in the local calendar.
    var due: String
    /// Slots missed in the last graded review; they are hidden first next time.
    var missed: [Int]
}

enum Day {
    /// Local calendar day as a sortable "yyyy-MM-dd" string.
    static func string(offset: Int = 0, from date: Date = Date(), calendar: Calendar = .current) -> String {
        let shifted = calendar.date(byAdding: .day, value: offset, to: date) ?? date
        let parts = calendar.dateComponents([.year, .month, .day], from: shifted)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// Whole days from one day string to another. Negative when `end` is earlier.
    static func distance(from start: String, to end: String, calendar: Calendar = .current) -> Int {
        func date(_ day: String) -> Date? {
            let parts = day.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 3 else { return nil }
            return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        }
        guard let from = date(start), let to = date(end) else { return 0 }
        return calendar.dateComponents([.day], from: from, to: to).day ?? 0
    }
}

/// Who made a bundled picture and under which license.
struct PictureCredit: Decodable {
    let id: String
    let credit: String
}
