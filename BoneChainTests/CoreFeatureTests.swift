import XCTest
@testable import BoneChain

/// Everything on the maps leads somewhere and has its picture.
final class MapTests: XCTestCase {
    private let store = Store(fileURL: nil)

    func testEveryRegionHasAMap() {
        XCTAssertEqual(Set(store.maps.map(\.region)), Set(BodyRegion.allCases))
    }

    func testEveryPlaceCanBeReachedAndEnlarged() {
        let details = Dictionary(uniqueKeysWithValues: store.details.map { ($0.id, $0) })
        for map in store.maps {
            var reached: Set<String> = [map.start]
            var queue = [map.start]
            while let id = queue.popLast() {
                for next in map.links.compactMap({ $0.other(than: id) }) where reached.insert(next).inserted {
                    queue.append(next)
                }
            }
            for spot in map.spots {
                XCTAssertTrue(reached.contains(spot.id), "\(spot.id) cannot be reached")
                XCTAssertFalse(details[spot.id]?.parts.isEmpty ?? true, "\(spot.id) has no named parts")
                XCTAssertNotNil(UIImage(named: "detail_\(spot.id).heic"), "\(spot.id) has no close-up")
                if let art = spot.art {
                    XCTAssertNotNil(store.artRects[art], "\(art) has no position")
                }
            }
        }
    }

    func testEveryChainHasARouteOfKnownPlaces() {
        for region in BodyRegion.allCases {
            let map = store.maps.first { $0.region == region }
            for item in store.base where item.region == region {
                let route = map?.routes[item.id] ?? []
                XCTAssertFalse(route.isEmpty, "\(item.id) has no route")
                XCTAssertTrue(route.allSatisfy { map?.spot($0) != nil }, "\(item.id) leads to an unknown place")
            }
        }
    }
}

/// Marks and reviews, and that they are still there after the app is opened again.
final class ProgressTests: XCTestCase {
    private var folder: URL!
    private var file: URL { folder.appendingPathComponent("progress.json") }

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: folder)
    }

    func testMarkedPlaceIsKeptAndCanBeTakenBack() throws {
        let store = Store(fileURL: file)
        let spot = try XCTUnwrap(store.maps.first?.spots.first)
        store.toggleKnown(spot)
        XCTAssertTrue(Store(fileURL: file).known.contains(spot.id))
        store.toggleKnown(spot)
        XCTAssertFalse(Store(fileURL: file).known.contains(spot.id))
    }

    func testMarkedItemLightsItsPlacesAndComesBack() throws {
        let store = Store(fileURL: file)
        let item = try XCTUnwrap(store.item(id: "a2"))
        let route = try XCTUnwrap(store.maps.compactMap { $0.routes["a2"] }.first)
        store.toggleKnown(item)
        XCTAssertTrue(store.isKnown(item))
        XCTAssertTrue(store.known.isSuperset(of: route))
        XCTAssertEqual(store.review(for: item)?.due, Day.string(offset: 1))
    }

    func testMissedItemReturnsTomorrowAndRecalledItemWaitsLonger() {
        let store = Store(fileURL: file)
        XCTAssertEqual(store.grade(itemID: "c2", hidden: [1, 2], marks: [1: true, 2: false], isRetry: false), [2])
        XCTAssertEqual(store.reviews["c2"]?.missed, [2])
        XCTAssertEqual(store.reviews["c2"]?.due, Day.string(offset: 1))

        XCTAssertEqual(store.grade(itemID: "c1", hidden: [1], marks: [1: true], isRetry: false), [])
        XCTAssertEqual(store.reviews["c1"]?.box, 1)
        XCTAssertEqual(Store.gaps, Store.gaps.sorted())
        XCTAssertEqual(Store(fileURL: file).reviews, store.reviews)
    }
}

/// The study material itself.
final class ContentTests: XCTestCase {
    private let store = Store(fileURL: nil)

    func testEverySubjectAndRegionHasItems() {
        for deck in CardDeck.allCases { XCTAssertFalse(store.cards(in: deck).isEmpty, deck.rawValue) }
        for region in BodyRegion.allCases { XCTAssertFalse(store.chains(in: region).isEmpty, region.rawValue) }
        XCTAssertEqual(Set(store.base.map(\.id)).count, store.base.count)
    }

    func testRelationsJoinExistingItems() {
        XCTAssertFalse(store.relations.isEmpty)
        for relation in store.relations {
            XCTAssertTrue((2...4).contains(relation.members.count), relation.id)
            for member in relation.members { XCTAssertNotNil(store.item(id: member.id), member.id) }
        }
    }

    func testEveryItemEndsInAQuiz() {
        for item in store.base {
            XCTAssertEqual(store.stages(for: item).first, .word)
            XCTAssertEqual(store.stages(for: item).last, .quiz)
        }
    }
}
