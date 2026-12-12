import Foundation

/// 앱·위젯 공통 시간 길이 라벨 표기. 화면은 시안의 "min/h", VoiceOver는 한국어 "분/시간"으로 같은 구조를 쓴다.
/// 라이브 액티비티의 분:초 시계와 시간 눈금자의 "N min"은 별도다. 로캘 형식을 쓰지 않아 천 단위 구분 기호가 없다.
enum ProfileTimeText {
    static func display(minutes: Int) -> String { format(minutes, hour: " h", minute: " min") }
    static func spoken(minutes: Int) -> String { format(minutes, hour: "시간", minute: "분") }
    private static func format(_ minutes: Int, hour: String, minute: String) -> String {
        guard minutes >= 60 else { return "\(minutes)\(minute)" }
        let hours = minutes / 60, rest = minutes % 60
        return rest == 0 ? "\(hours)\(hour)" : "\(hours)\(hour) \(rest)\(minute)"
    }
}
