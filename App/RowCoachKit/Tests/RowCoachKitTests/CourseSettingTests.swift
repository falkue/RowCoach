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
}
