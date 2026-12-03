import XCTest
@testable import RowCoachKit

/// course.json "setting": Höhlenstrecken (cave.py) werden unbeleuchtet mit Höhlenlicht gezeigt.
final class CourseSettingTests: XCTestCase {
    private func course(_ extra: String) throws -> Course {
        let json = #"{"id":"x","title":"X","region":"R","scene":"","qualities":[],"one_way_m":1,"total_m":2,"turns":1,"lake_level_m":0,"path_xz":[],"attribution":""\#(extra)}"#
        return try JSONDecoder().decode(Course.self, from: Data(json.utf8))
    }

    func testCaveSetting() throws {
        let c = try course(#","setting":"cave""#)
        XCTAssertTrue(c.isCave)
        let back = try JSONDecoder().decode(Course.self, from: JSONEncoder().encode(c))
        XCTAssertTrue(back.isCave)
    }

    func testMissingOrUnknownSetting() throws {
        XCTAssertFalse(try course("").isCave)
        XCTAssertFalse(try course(#","setting":"space""#).isCave)
        XCTAssertNil(try course(#","setting":7"#).setting)     // tolerant: falscher Typ macht die Strecke nicht unlesbar
    }

    func testWaterClarity() throws {
        XCTAssertEqual(try course("").resolvedWaterClarity, 0)
        XCTAssertEqual(try course(#","water_clarity":0.72"#).resolvedWaterClarity, 0.72, accuracy: 1e-9)
        XCTAssertEqual(try course(#","water_clarity":3"#).resolvedWaterClarity, 0.9)
        XCTAssertEqual(try course(#","water_clarity":-1"#).resolvedWaterClarity, 0)
        XCTAssertNil(try course(#","water_clarity":"klar""#).waterClarity)
    }

    func testCaveSpans() throws {
        let c = try course(#","setting":"cave","cave_spans":[[520,2820],[3000,2900],[1]]"#)
        XCTAssertEqual(c.caveSpans ?? [], [[520, 2820]])     // ungültige Abschnitte fallen weg
        XCTAssertTrue(c.hasDaylightSections)
        XCTAssertFalse(try course(#","setting":"cave""#).hasDaylightSections)
        XCTAssertFalse(try course(#","cave_spans":[[1,2]]"#).hasDaylightSections)   // nur bei Höhlen
    }
}
