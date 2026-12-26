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

    func testCardsAreTiedToKnownPlaces() {
        let spots = Set(store.maps.flatMap(\.spots).map(\.id))
        for item in store.base { XCTAssertTrue(spots.isSuperset(of: item.places ?? []), item.id) }
    }

    /// Every organ of the chest tells its structure, how it works and what goes wrong, as far as the subjects are on.
    func testChestOrgansHaveAllThreeLayersAndFollowTheSwitches() throws {
        let chest = try XCTUnwrap(store.maps.first { $0.region == .chest })
        for spot in chest.spots where spot.layer == 2 {
            XCTAssertEqual(store.layers(of: spot).map(\.deck), [.anatomy, .physiology, .pathology], spot.id)
        }
        let heart = try XCTUnwrap(chest.spot("heart"))
        store.set([.pathology], isOn: false)
        XCTAssertEqual(store.layers(of: heart).map(\.deck), [.anatomy, .physiology])
        store.set([.anatomy], isOn: false)
        XCTAssertEqual(store.layers(of: heart).map(\.deck), [.physiology])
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

/// Turning subjects on and off.
final class SubjectTests: XCTestCase {
    private let store = Store(fileURL: nil)

    func testEverythingStartsOnAndEveryDeckIsInASubject() {
        XCTAssertEqual(store.activeItems.count, store.allItems.count)
        XCTAssertEqual(Subject.all.flatMap(\.decks).count, CardDeck.allCases.count)
        XCTAssertEqual(Set(Subject.all.flatMap(\.decks)), Set(CardDeck.allCases))
    }

    func testAnatomyAloneShowsOnlyAnatomy() {
        store.set(CardDeck.allCases.filter { $0 != .anatomy }, isOn: false)
        XCTAssertFalse(store.activeItems.isEmpty)
        XCTAssertTrue(store.activeItems.allSatisfy { $0.deck == .anatomy })
        XCTAssertTrue(store.showsBody)
        for region in BodyRegion.allCases { XCTAssertTrue(store.chains(in: region).isEmpty) }
    }

    func testReviewsLeaveWithTheirDeckAndComeBack() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
        defer { try? FileManager.default.removeItem(at: file) }
        // One card and one chain, both long due.
        let saved = #"{"reviews":{"pt1":{"box":2,"due":"2020-01-01","missed":[]},"c1":{"box":2,"due":"2020-01-01","missed":[]}},"mine":[]}"#
        try Data(saved.utf8).write(to: file)
        let store = Store(fileURL: file)
        XCTAssertEqual(store.dueCount, 2)

        store.set([.pathology], isOn: false)
        XCTAssertEqual(store.dueCount, 0)
        XCTAssertTrue(store.dueSession().isEmpty)

        let reopened = Store(fileURL: file)
        XCTAssertFalse(reopened.isOn(.pathology))
        reopened.set([.pathology], isOn: true)
        XCTAssertEqual(Set(reopened.dueSession()), ["pt1", "c1"])
    }

    func testRelationsNeedAllTheirItems() {
        store.set([.pathology], isOn: false)
        let ids = Set(store.activeItems.map(\.id))
        XCTAssertLessThan(store.activeRelations.count, store.relations.count)
        for relation in store.activeRelations { XCTAssertTrue(relation.members.allSatisfy { ids.contains($0.id) }) }
    }

    func testOwnChainsStayAndTheLastDeckCannotBeTurnedOff() {
        var own = store.base[0]
        own.id = "mine-1"
        own.isMine = true
        store.saveMine(own)
        store.set(CardDeck.allCases.filter { $0 != .physiology }, isOn: false)
        XCTAssertTrue(store.activeItems.contains { $0.id == "mine-1" })
        store.set([.physiology], isOn: false)
        XCTAssertTrue(store.isOn(.physiology))
    }
}

/// The original term and the Korean one.
final class TermTests: XCTestCase {
    func testOriginalLeadsAndMissingOneFallsBackToKorean() {
        XCTAssertTrue(TermOrder.original.pair("심장", "Heart") == ("Heart", "심장"))
        XCTAssertTrue(TermOrder.korean.pair("심장", "Heart") == ("심장", "Heart"))
        XCTAssertTrue(TermOrder.koreanOnly.pair("심장", "Heart") == ("심장", nil))
        XCTAssertTrue(TermOrder.original.pair("심장", nil) == ("심장", nil))
        XCTAssertTrue(TermOrder.original.pair("심장", "") == ("심장", nil))
    }

    /// Symptoms and care are numbered on the picture, so both languages must list as many.
    func testBothLanguagesListTheSameSymptomsAndCare() {
        for item in Store(fileURL: nil).base where item.kind == .chain {
            for slot in 3...4 {
                XCTAssertEqual(ChainScene.parts(of: item.slots[slot]).count, ChainScene.parts(of: item.original(at: slot)).count, "\(item.id) \(slot)")
            }
        }
    }
}
