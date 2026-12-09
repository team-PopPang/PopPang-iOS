import Foundation

/// 팝업이 지금 운영 중인지 판정한다. 상세 화면의 "운영 중" 배지가 쓴다.
///
/// 규칙은 Android `isPopupOpenAt`(`PopupVisitInfo.kt`)과 같다. 두 앱이 같은 순간에 같은 배지를 보여야 한다.
/// - 현재 시각은 기기 시간대와 상관없이 서울 시각으로 본다.
/// - 기간은 첫날 · 마지막 날을 포함한다. 시작 시각은 포함하고 종료 시각은 뺀다.
/// - 종료 `24:00`은 자정이다. 종료가 시작보다 이르면 자정을 넘긴 운영이고, 새벽 시각은 전날 기간으로 판정한다.
/// - 시작과 종료가 같거나(종료 `24:00` 제외) 시각을 읽지 못하면 운영 중이 아니다.
enum PopupOpenStatus {
    static let seoulCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul") ?? TimeZone(secondsFromGMT: 9 * 3600)!
        return calendar
    }()

    /// - Parameters:
    ///   - startDate: 기간 첫날. `DateFormatter.popupDateFormat`이 기기 시간대로 읽은 값이다.
    ///   - endDate: 기간 마지막 날. 같은 방식으로 읽은 값이다.
    ///   - openTime: 운영 시작 시각 `HH:mm`(뒤에 초가 붙어도 앞 다섯 글자만 본다)
    ///   - closeTime: 운영 종료 시각 `HH:mm`. `24:00`은 자정이다.
    ///   - now: 지금 시각
    ///   - dateCalendar: 기간 날짜를 읽은 달력. 날짜를 읽을 때 쓴 기기 달력과 같아야 연 · 월 · 일이 그대로 나온다.
    static func isOpen(
        startDate: Date,
        endDate: Date,
        openTime: String?,
        closeTime: String?,
        now: Date,
        dateCalendar: Calendar = .current
    ) -> Bool {
        guard let openTime, let closeTime,
              let opens = minutes(openTime)
        else { return false }

        let closesAtMidnight = closeTime.hasPrefix("24:00")
        guard let closes = closesAtMidnight ? 0 : minutes(closeTime) else { return false }
        if opens == closes && closesAtMidnight == false {
            return false
        }

        let calendar = seoulCalendar
        let nowParts = calendar.dateComponents([.hour, .minute], from: now)
        guard let hour = nowParts.hour, let minute = nowParts.minute else { return false }
        let time = hour * 60 + minute

        // 자정을 넘긴 운영의 새벽 시각은 전날 운영으로 본다.
        let overnight = closes <= opens
        let operatingDate = overnight && time < closes
            ? calendar.date(byAdding: .day, value: -1, to: now) ?? now
            : now
        guard let day = Day(operatingDate, calendar: calendar),
              let first = Day(startDate, calendar: dateCalendar),
              let last = Day(endDate, calendar: dateCalendar),
              first <= day, day <= last
        else { return false }

        return overnight ? (time >= opens || time < closes) : (time >= opens && time < closes)
    }

    /// `HH:mm`(앞 다섯 글자)을 자정부터의 분으로 바꾼다. 00:00 ~ 23:59만 받는다.
    private static func minutes(_ text: String) -> Int? {
        let value = Array(text.prefix(5))
        guard value.count == 5, value[2] == ":",
              let hour = Int(String(value[0...1])), let minute = Int(String(value[3...4])),
              value[0...1].allSatisfy(\.isASCII), value[3...4].allSatisfy(\.isASCII),
              (0..<24).contains(hour), (0..<60).contains(minute)
        else { return nil }
        return hour * 60 + minute
    }

    /// 연 · 월 · 일만 비교한다.
    private struct Day: Comparable {
        let year: Int
        let month: Int
        let day: Int

        init?(_ date: Date, calendar: Calendar) {
            let parts = calendar.dateComponents([.year, .month, .day], from: date)
            guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
            self.year = year
            self.month = month
            self.day = day
        }

        static func < (lhs: Day, rhs: Day) -> Bool {
            (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
        }
    }
}
