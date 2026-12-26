import CoreGraphics
import Foundation

/// A region as places and the ways between them. Written by docs/skeleton/maps.py.
struct RegionMap: Decodable {
    /// A bone, muscle or organ. Symptoms are not places: they start from the place whose damage causes them.
    struct Spot: Identifiable, Decodable {
        let id: String
        /// 0 bone, 1 muscle, 2 organ or vessel.
        let layer: Int
        let name: String
        let nameEn: String
        /// Name in `arts.json`. Bones are part of the skeleton drawing and have none.
        let art: String?
        let at: [Double]
        /// Chains whose symptoms start here. Empty for a layer that is only passed through.
        let items: [String]

        var point: CGPoint { CGPoint(at) }
        /// Without the older term in brackets, for buttons.
        func shortName(in order: TermOrder) -> String {
            order.shortName(name, nameEn)
        }
    }

    struct Link: Decodable {
        let ends: [String]
        let why: String

        func other(than id: String) -> String? {
            guard ends.contains(id) else { return nil }
            return ends.first { $0 != id }
        }
    }

    enum Direction: CaseIterable {
        case across, deeper, outward
    }

    let region: BodyRegion
    let start: String
    let spots: [Spot]
    let links: [Link]
    /// The places each chain leads through, by item ID.
    let routes: [String: [String]]

    func spot(_ id: String) -> Spot? { spots.first { $0.id == id } }

    func neighbours(of spot: Spot, _ direction: Direction) -> [Spot] {
        links.compactMap { $0.other(than: spot.id) }.compactMap { self.spot($0) }.filter { other in
            switch direction {
            case .across: return other.layer == spot.layer
            case .deeper: return other.layer > spot.layer
            case .outward: return other.layer < spot.layer
            }
        }
    }

    func why(from first: String, to second: String) -> String? {
        links.first { $0.other(than: first) == second }?.why
    }
}

/// How well the learner knows a place on the map.
enum PlaceState {
    case unseen, seen, known

    var label: String {
        switch self {
        case .unseen: return String(localized: "아직 안 가 본 곳")
        case .seen: return String(localized: "가 본 곳")
        case .known: return String(localized: "외운 곳")
        }
    }
}
