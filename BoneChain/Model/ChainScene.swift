import CoreGraphics
import Foundation

/// How a chain is shown on the body: what lies on the bone, what lies under that, and where it is felt and cared for.
/// Every place is in the skeleton drawing's own coordinates.
struct ChainScene: Identifiable, Decodable {
    struct Care: Decodable {
        /// `nil` for care that has no place on the body, such as calling for help.
        let at: [Double]?
        let symbol: String
    }

    let id: String
    /// Names in `arts.json`.
    let muscle: [String]
    let organ: [String]
    /// The spot on each drawing that its name means.
    let muscleAt: [Double]
    let organAt: [Double]
    /// The spot on the organ the symptoms start from.
    let source: [Double]
    /// One entry per symptom, in the order the slot lists them; each may show in several places.
    let symptom: [[[Double]]]
    /// One entry per action, in the order the slot lists them.
    let care: [Care]

    var sourcePoint: CGPoint { CGPoint(source) }

    /// What the name of the bone, the muscle or the organ points at.
    func namedPoint(at step: Int, pin: CGPoint?) -> CGPoint {
        switch step {
        case 0: return pin ?? sourcePoint
        case 1: return CGPoint(muscleAt)
        default: return CGPoint(organAt)
        }
    }

    /// "A, B. C" → ["A", "B", "C"], leaving anything inside brackets whole.
    static func parts(of text: String) -> [String] {
        var parts: [String] = []
        var part = ""
        var depth = 0
        for character in text {
            if character == "(" { depth += 1 }
            if character == ")" { depth -= 1 }
            if character == " ", depth == 0, let last = part.last, ",.;".contains(last) {
                parts.append(String(part.dropLast()))
                part = ""
            } else {
                part.append(character)
            }
        }
        return part.isEmpty ? parts : parts + [part]
    }
}

extension CGPoint {
    init(_ pair: [Double]) {
        self.init(x: pair.first ?? 0, y: pair.last ?? 0)
    }
}
