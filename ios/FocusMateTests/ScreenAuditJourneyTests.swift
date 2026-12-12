import Foundation
import XCTest
@testable import FocusMate

/// 화면 감사 반영: 후보 하나 자동 선택, 후보 없음 때 가까운 시간 제안, 추천 정류장 규칙.
final class ScreenAuditJourneyTests: XCTestCase {
    private typealias F = RouteCatalogFixture

    /// A→B→C→A 순환, 구간 600초씩. 출발 A에서 후보가 되는 분: 19~21, 39~41, 49~51 … (3번째 정류장은 출발지로 돌아와 제외)
    private func loop(routes count: Int) throws -> RouteCatalog {
        let stops = [F.stop("A", "에이", 0), F.stop("B", "비", 1), F.stop("C", "씨", 2)]
        let routes = (1...count).map {
            F.route("r\($0)", number: "\($0)", stops: ["A", "B", "C"], in: stops, seconds: [600, 600, 600])
        }
        return try F.make(stops: stops, routes: routes)
    }

    private let origin = RouteOrigin(stopIndex: 0, stopID: "A", name: "에이", boundLabel: nil)

    func test_후보가_하나이면_자동으로_선택되고_분을_바꾸면_다시_고른다() throws {
        let catalog = try loop(routes: 1)
        var draft = JourneyPlanDraft()
        draft.setMinutes(20)
        draft.settle(origin: origin, catalog: catalog)
        XCTAssertEqual(draft.selectedRouteID, "r1")

        draft.setMinutes(40)
        XCTAssertNil(draft.selectedRouteID)
        draft.settle(origin: origin, catalog: catalog)
        XCTAssertEqual(draft.selectedRouteID, "r1")
    }

    func test_후보가_둘이면_자동_선택하지_않는다() throws {
        var draft = JourneyPlanDraft()
        draft.setMinutes(20)
        draft.settle(origin: origin, catalog: try loop(routes: 2))
        XCTAssertNil(draft.selectedRouteID)
    }

    func test_후보가_없으면_아래_위_가장_가까운_가능_시간을_제안한다() throws {
        let catalog = try loop(routes: 1)
        var draft = JourneyPlanDraft()
        draft.settle(origin: origin, catalog: catalog)
        XCTAssertEqual(draft.minutes, 25)
        XCTAssertEqual(draft.suggestedMinutes, [21, 39])
        XCTAssertNil(draft.selectedRouteID)

        draft.setMinutes(20)
        draft.settle(origin: origin, catalog: catalog)
        XCTAssertEqual(draft.suggestedMinutes, [])
    }

    func test_범위_끝에서는_한쪽만_제안하고_30분_밖은_찾지_않는다() throws {
        let catalog = try loop(routes: 1)
        var draft = JourneyPlanDraft()
        draft.setMinutes(15)
        draft.settle(origin: origin, catalog: catalog)
        XCTAssertEqual(draft.suggestedMinutes, [19])

        let far = try F.make(stops: [F.stop("A", "에이", 0), F.stop("B", "비", 1)],
                             routes: [F.route("r", stops: ["A", "B"], in: [F.stop("A", "에이", 0), F.stop("B", "비", 1)],
                                              seconds: [7200, 7200])])
        draft.setMinutes(60)
        draft.settle(origin: origin, catalog: far)
        XCTAssertEqual(draft.suggestedMinutes, [])
    }

    func test_추천_정류장은_지나는_노선이_많은_순_같으면_이름_순이다() throws {
        let stops = [F.stop("A", "나", 0), F.stop("B", "가", 1), F.stop("C", "다", 2), F.stop("D", "라", 3)]
        let routes = [
            F.route("r1", stops: ["A", "B", "C"], in: stops),
            F.route("r2", stops: ["B", "C", "D"], in: stops),
            F.route("r3", stops: ["C", "D", "A"], in: stops),
        ]
        let catalog = try F.make(stops: stops, routes: routes)
        XCTAssertEqual(StationSearch.recommended(in: catalog, count: 3).map(\.id), ["C", "B", "A"])
        XCTAssertEqual(StationSearch.recommended(in: catalog).map(\.id), ["C", "B", "A", "D"])
    }

    func test_추천_정류장은_빈_검색어에서_고를_수_있고_검색어가_있으면_결과_안에서만_고른다() throws {
        let stops = [F.stop("A", "에이", 0), F.stop("B", "비", 1)]
        let catalog = try F.make(stops: stops, routes: [F.route("r1", stops: ["A", "B"], in: stops)])
        var state = StationSearchState()
        XCTAssertFalse(state.select("A", in: catalog))
        state.loadRecommended(in: catalog)
        XCTAssertTrue(state.select("A", in: catalog))
        XCTAssertEqual(state.selectedOption(in: catalog)?.id, "A")
        state.query = "비"
        XCTAssertNil(state.selectedOption(in: catalog))
    }
}
