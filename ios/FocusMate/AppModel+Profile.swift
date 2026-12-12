import Foundation

// 마이페이지 읽기·이동. 통계는 records 집계만 읽고 저장하지 않는다.
enum ProfileMenuItem {
    case settings, dataSource
    var destination: Destination {
        switch self {
        case .settings: .settings
        case .dataSource: .dataSource
        }
    }
}

enum ProfileStats: Equatable {
    case loaded(RecordLifetimeSummary), unavailable

    /// 기록이 하나라도 유효하지 않으면 일부만 합산하지 않고 unavailable로 둔다.
    static func from(_ records: RecordSection?) -> ProfileStats {
        guard let summary = try? records?.lifetimeSummary() else { return .unavailable }
        return .loaded(summary)
    }
}

/// 메인 "오늘 N번 · M 집중했어요" 한 줄. 기록이 없으면 nil이다.
struct TodayRecordSummary: Equatable {
    let count: Int
    let minutes: Int
    var text: String { "오늘 \(count)번 · \(ProfileTimeText.display(minutes: minutes)) 집중했어요" }

    /// 검증 없이 날짜 키만 비교하는 가벼운 집계다. 기록 시간대의 오늘 키를 받는다.
    static func from(_ records: RecordSection?, today: RecordDay) -> TodayRecordSummary? {
        let matches = (records?.items ?? []).filter { $0.date == today.key }
        guard !matches.isEmpty else { return nil }
        return TodayRecordSummary(count: matches.count, minutes: matches.reduce(0) { $0 + $1.minutes })
    }
}

extension AppModel {
    var todayRecordLine: String? {
        let today = RecordDay.from(recordClock.now(), timeZone: recordClock.timeZone())
        return TodayRecordSummary.from(snapshot?.records, today: today)?.text
    }

    var profileStats: ProfileStats { ProfileStats.from(snapshot?.records) }

    @discardableResult func openFromProfile(_ item: ProfileMenuItem) -> Bool {
        guard path.last == .profile else { return false }
        open(item.destination)
        return path.last == item.destination
    }
}
