import Core
import Foundation

/// 상세 화면과 카드가 쓰는 날짜 · 시간 표기 (`Docs/specs/01_popup-detail-v2-improvement` D-12)
///
/// 날짜는 `DateFormatter.popupDateFormat`처럼 기기 시간대로 읽은 값이라, 같은 시간대로 다시 쓴다.
enum PopupDetailFormat {
    /// 기간 "yy.MM.dd ~ yy.MM.dd"
    static func period(start: Date, end: Date) -> String {
        let start = DateFormatter.popupDateFormat.string(from: start)
        let end = DateFormatter.popupDateFormat.string(from: end)
        return String(localized: "\(start) ~ \(end)", bundle: .module, comment: "Popup period: start date ~ end date")
    }

    /// 카드 기간 "MM.dd ~ MM.dd"
    static func cardPeriod(start: Date, end: Date) -> String {
        let start = cardDateFormatter.string(from: start)
        let end = cardDateFormatter.string(from: end)
        return String(localized: "\(start) ~ \(end)", bundle: .module, comment: "Popup period: start date ~ end date")
    }

    /// 운영 시간 "HH:mm – HH:mm". 시작 · 종료 중 하나라도 비면 `nil`이다. 서버가 초까지 보내면 앞 다섯 글자만 쓴다.
    static func openingHours(open: String?, close: String?) -> String? {
        guard let open = open?.trimmingCharacters(in: .whitespaces), open.isEmpty == false,
              let close = close?.trimmingCharacters(in: .whitespaces), close.isEmpty == false
        else { return nil }
        return "\(open.prefix(5)) – \(close.prefix(5))"
    }

    private static let cardDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM.dd"
        formatter.locale = Locale(identifier: "ko_KR")
        return formatter
    }()
}
