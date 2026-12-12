import Foundation

/// 고른 시간에 맞는 노선 하나와 그 도착지(서울 전체 데이터).
struct RouteCandidate: Identifiable, Equatable {
    let routeID: String
    let busNumber: String
    let busKind: String
    let minutes: Int
    let stops: Int
    let destinationStopID: String
    let destination: String
    let leg: RouteLeg

    var id: String { routeID }

    var distanceText: String { RouteCandidates.distanceText(meters: leg.distanceMeters) }

    var accessibilityLabel: String { "\(busKind) \(busNumber)번, \(destination), \(minutes)분, \(stops)정류장" }
}

/// FR-4·BR-8: 출발 정류장을 지나는 노선마다 후보 1건, 시간 차이 → 노선 번호 순, 최대 20건.
enum RouteCandidates {
    static let limit = 20

    /// 0.1km 단위 반올림. 정수 km면 소수점을 붙이지 않는다.
    static func distanceText(meters: Int) -> String {
        let tenths = (meters + 50) / 100
        return tenths % 10 == 0 ? "\(tenths / 10)km" : "\(tenths / 10).\(tenths % 10)km"
    }

    /// 후보가 없을 때 고른 시간에서 가장 가까운 아래·위 가능 시간(최대 2개, 오름차순). ±30분 안에서만 찾는다.
    static func nearestAvailableMinutes(around minutes: Int, originStop: Int, in catalog: RouteCatalog) -> [Int] {
        let range = JourneyPlanner.minuteRange
        func hasCandidate(_ value: Int) -> Bool {
            !candidates(minutes: value, originStop: originStop, in: catalog).isEmpty
        }
        let below = stride(from: minutes - 1, through: max(range.lowerBound, minutes - 30), by: -1).first(where: hasCandidate)
        let above = stride(from: minutes + 1, through: min(range.upperBound, minutes + 30), by: 1).first(where: hasCandidate)
        return [below, above].compactMap { $0 }
    }

    static func candidates(minutes: Int, originStop: Int, in catalog: RouteCatalog) -> [RouteCandidate] {
        let legs = catalog.visits(stopIndex: originStop).compactMap { visit in
            RouteLegFinder.leg(route: visit.route, originStop: originStop, minutes: minutes, in: catalog)
        }
        return legs
            .sorted { ($0.differenceSeconds, $0.routeIndex) < ($1.differenceSeconds, $1.routeIndex) }
            .prefix(limit)
            .map { leg in
                let route = catalog.routes[leg.routeIndex]
                let destination = catalog.stops[leg.stopIndices[leg.stopIndices.count - 1]]
                return RouteCandidate(routeID: route.id, busNumber: route.number, busKind: route.kind,
                                      minutes: minutes, stops: leg.segmentSeconds.count,
                                      destinationStopID: destination.id, destination: destination.name, leg: leg)
            }
    }
}
