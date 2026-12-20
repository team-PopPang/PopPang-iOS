import Foundation
import Testing
@testable import PopupDetailFeatureV2

/// "운영 중" 판정 규칙. 기준은 Android `isPopupOpenAt`(`PopupVisitInfo.kt`, main 7cef3a8)이다.
struct PopupOpenStatusTests {
    /// 기간 날짜는 기기 달력으로 읽은 값이라, 테스트는 기기 시간대를 뉴욕으로 두어 서울과 일부러 다르게 한다.
    private static let deviceCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }()

    private static func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        deviceCalendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    /// 서울 시각
    private static func seoul(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
        PopupOpenStatus.seoulCalendar.date(from: DateComponents(
            year: year, month: month, day: day, hour: hour, minute: minute, second: second
        ))!
    }

    private func isOpen(
        start: Date = day(2026, 12, 1),
        end: Date = day(2026, 12, 31),
        open: String? = "19:00",
        close: String? = "21:30",
        now: Date
    ) -> Bool {
        PopupOpenStatus.isOpen(
            startDate: start,
            endDate: end,
            openTime: open,
            closeTime: close,
            now: now,
            dateCalendar: Self.deviceCalendar
        )
    }

    @Test("시작 시각은 포함하고 종료 시각은 빼요")
    func boundaries() {
        #expect(isOpen(now: Self.seoul(2026, 12, 8, 18, 59, 59)) == false)
        #expect(isOpen(now: Self.seoul(2026, 12, 8, 19, 0)))
        #expect(isOpen(now: Self.seoul(2026, 12, 8, 21, 29, 59)))
        #expect(isOpen(now: Self.seoul(2026, 12, 8, 21, 30)) == false)
    }

    @Test("서버가 초까지 보내도 앞의 시:분만 써요")
    func secondsInTime() {
        #expect(isOpen(open: "19:00:00", close: "21:30:00", now: Self.seoul(2026, 12, 8, 20, 0)))
    }

    @Test("기간 첫날과 마지막 날을 포함하고, 기간 밖이면 아니에요")
    func period() {
        #expect(isOpen(now: Self.seoul(2026, 12, 1, 20, 0)))
        #expect(isOpen(now: Self.seoul(2026, 12, 31, 20, 0)))
        #expect(isOpen(now: Self.seoul(2026, 11, 30, 20, 0)) == false)
        #expect(isOpen(now: Self.seoul(2027, 1, 1, 20, 0)) == false)
    }

    @Test("시작과 종료가 같으면 운영 중이 아니에요")
    func sameOpenAndClose() {
        #expect(isOpen(open: "10:00", close: "10:00", now: Self.seoul(2026, 12, 8, 10, 0)) == false)
        #expect(isOpen(open: "10:00", close: "10:00", now: Self.seoul(2026, 12, 8, 15, 0)) == false)
    }

    @Test("종료 24:00은 자정이에요")
    func midnightClose() {
        #expect(isOpen(open: "10:00", close: "24:00", now: Self.seoul(2026, 12, 8, 23, 59)))
        #expect(isOpen(open: "10:00", close: "24:00", now: Self.seoul(2026, 12, 9, 0, 0)) == false)
        #expect(isOpen(open: "00:00", close: "24:00", now: Self.seoul(2026, 12, 8, 3, 0)))
    }

    @Test("자정을 넘기는 운영은 새벽 시각을 전날 기간으로 판정해요")
    func overnight() {
        // 22:00–02:00, 기간 12.01 ~ 12.31
        #expect(isOpen(open: "22:00", close: "02:00", now: Self.seoul(2026, 12, 8, 23, 0)))
        #expect(isOpen(open: "22:00", close: "02:00", now: Self.seoul(2026, 12, 9, 1, 0)))
        #expect(isOpen(open: "22:00", close: "02:00", now: Self.seoul(2026, 12, 9, 2, 0)) == false)
        #expect(isOpen(open: "22:00", close: "02:00", now: Self.seoul(2026, 12, 9, 12, 0)) == false)
        // 첫날 새벽 01:00은 전날(11.30) 운영이라 기간 밖이에요. 마지막 날 다음 날 새벽은 마지막 날 운영이에요.
        #expect(isOpen(open: "22:00", close: "02:00", now: Self.seoul(2026, 12, 1, 1, 0)) == false)
        #expect(isOpen(open: "22:00", close: "02:00", now: Self.seoul(2027, 1, 1, 1, 0)))
    }

    @Test("시각을 읽지 못하거나 없으면 운영 중이 아니에요", arguments: [
        (String?.none, String?.some("21:30")),
        ("19:00", nil),
        ("", "21:30"),
        ("7:00", "21:30"),
        ("19:00", "25:00"),
        ("24:00", "02:00"),
        ("ab:cd", "21:30"),
    ])
    func unreadable(times: (String?, String?)) {
        #expect(isOpen(open: times.0, close: times.1, now: Self.seoul(2026, 12, 8, 20, 0)) == false)
    }

    @Test("기기 시간대와 상관없이 서울 시각으로 판정해요")
    func seoulTime() {
        // 서울 12.08 20:00 = 뉴욕 12.08 06:00. 기기 시각으로 보면 운영 전이지만 서울 기준이면 운영 중이에요.
        #expect(isOpen(now: Self.seoul(2026, 12, 8, 20, 0)))
        // 서울 12.01 09:00 = 뉴욕 11.30 19:00. 서울 날짜(12.01)로 기간을 봐요.
        #expect(isOpen(open: "09:00", close: "18:00", now: Self.seoul(2026, 12, 1, 9, 0)))
    }
}
