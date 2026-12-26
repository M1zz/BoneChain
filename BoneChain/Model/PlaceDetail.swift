import CoreGraphics

/// A place drawn by itself with the names of its parts. Written by docs/skeleton/details.py.
struct PlaceDetail: Decodable {
    struct Part: Decodable {
        let name: String
        let nameEn: String
        let at: [Double]
        let note: String

        var point: CGPoint { CGPoint(at) }
    }

    /// The place on the map.
    let id: String
    /// What the picture covers, in the drawing's coordinates.
    let rect: [Double]
    let parts: [Part]

    var frame: CGRect { CGRect(x: rect[0], y: rect[1], width: rect[2], height: rect[3]) }
}

/// One way of looking at a place. Anatomy has the named parts of the drawing instead of items.
struct PlaceLayer: Identifiable {
    let deck: CardDeck
    let items: [StudyItem]
    var id: CardDeck { deck }
}
