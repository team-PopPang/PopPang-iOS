import Domain
import Foundation
import Testing
@testable import Data

/// 상세 응답에서 출처 링크와 추천 대상을 읽는 규칙을 확인한다.
/// 출처 판별 순서는 Android `PopupSourceLink.kt`(main 7cef3a8)와 같다.
struct PopupDetailMappingTests {
    // MARK: - 출처 링크

    @Test("인스타그램 주소는 하위 도메인이어도 인스타그램이다", arguments: [
        "https://www.instagram.com/p/abc",
        "https://instagram.com/p/abc",
        "https://m.INSTAGRAM.com/p/abc",
    ])
    func instagram(url: String) throws {
        let link = PopupFieldMapping.sourceLink(instaPostUrl: url, instaPostId: nil)

        #expect(link == .instagram(try #require(URL(string: url))))
    }

    @Test("x.com · twitter.com 주소는 하위 도메인이어도 X이고, 앞에 x_가 붙어도 같은 주소다", arguments: [
        "https://x.com/poppang/status/123",
        "https://twitter.com/poppang/status/123",
        "https://mobile.twitter.com/poppang/status/123",
    ])
    func xHost(url: String) throws {
        let expected = PopupSourceLink.x(try #require(URL(string: url)))

        #expect(PopupFieldMapping.sourceLink(instaPostUrl: url, instaPostId: nil) == expected)
        #expect(PopupFieldMapping.sourceLink(instaPostUrl: "x_\(url)", instaPostId: nil) == expected)
    }

    @Test("x_ 뒤가 숫자면 그 번호의 X 게시물 주소를 만든다. 링크에 없으면 게시물 ID를 본다")
    func xStatusId() throws {
        let expected = PopupSourceLink.x(try #require(URL(string: "https://x.com/i/web/status/1234567890123456789")))

        #expect(PopupFieldMapping.sourceLink(instaPostUrl: "x_1234567890123456789", instaPostId: nil) == expected)
        #expect(PopupFieldMapping.sourceLink(instaPostUrl: nil, instaPostId: "x_1234567890123456789") == expected)
        #expect(PopupFieldMapping.sourceLink(instaPostUrl: "  x_1234567890123456789  ", instaPostId: nil) == expected)
    }

    @Test("그 밖의 http · https 주소는 홈페이지다", arguments: [
        "https://popup.example.com",
        "http://example.org/event",
    ])
    func website(url: String) throws {
        let link = PopupFieldMapping.sourceLink(instaPostUrl: url, instaPostId: nil)

        #expect(link == .website(try #require(URL(string: url))))
    }

    @Test("비었거나 쓸 수 없는 링크면 출처가 없다", arguments: [
        nil,
        "",
        "   ",
        "abc",
        "x_abc",
        "x_unknown",
        "x_https://example.org/event",
        "javascript:alert(1)",
        "ftp://example.org/file",
        "https://user:pass@instagram.com/p/abc",
        "https://user@example.org",
    ] as [String?])
    func unusable(url: String?) {
        #expect(PopupFieldMapping.sourceLink(instaPostUrl: url, instaPostId: nil) == nil)
    }

    @Test("링크가 없고 게시물 ID가 인스타그램 ID면 출처가 없다")
    func instagramIdOnly() {
        #expect(PopupFieldMapping.sourceLink(instaPostUrl: nil, instaPostId: "C1abcDEF") == nil)
    }

    // MARK: - 추천 대상

    @Test("추천 대상은 앞뒤 공백을 빼고, 비면 nil이며, 안의 줄바꿈은 그대로 둔다")
    func recommendedAudience() {
        #expect(PopupFieldMapping.recommendedAudience(nil) == nil)
        #expect(PopupFieldMapping.recommendedAudience("") == nil)
        #expect(PopupFieldMapping.recommendedAudience(" \n ") == nil)
        #expect(PopupFieldMapping.recommendedAudience("\n 전시를 좋아하는 분\n주말 나들이 \n") == "전시를 좋아하는 분\n주말 나들이")
    }

    // MARK: - 상세 응답 전체

    @Test("상세 응답에 추천 대상 키가 없어도 읽고, 출처 링크는 nil이다")
    func detailWithoutNewFields() throws {
        let detail = try decode(Self.detailJSON(instaPostUrl: "null", extra: ""))

        #expect(detail.recommendedAudience == nil)
        #expect(detail.sourceLink == nil)
        #expect(detail.instaPostUrl == nil)
    }

    @Test("상세 응답의 추천 대상과 X 링크를 PopupDetail로 옮긴다")
    func detailWithNewFields() throws {
        let detail = try decode(Self.detailJSON(
            instaPostUrl: #""x_https://x.com/poppang/status/1""#,
            extra: #","recommendedAudience":"  전시를 좋아하는 분  ""#
        ))

        #expect(detail.recommendedAudience == "전시를 좋아하는 분")
        #expect(detail.sourceLink == .x(try #require(URL(string: "https://x.com/poppang/status/1"))))
    }

    private func decode(_ json: String) throws -> PopupDetail {
        try JSONDecoder().decode(PopupDetailDTO.self, from: Data(json.utf8)).toEntity()
    }

    private static func detailJSON(instaPostUrl: String, extra: String) -> String {
        """
        {"popupUuid":"popup-1","name":"성수 팝업","startDate":"26.05.01","endDate":"26.05.31","openTime":"10:00","closeTime":"20:00","address":"서울 성동구","roadAddress":null,"region":"서울","latitude":37.544,"longitude":127.055,"instaPostId":null,"instaPostUrl":\(instaPostUrl),"captionSummary":"요약","imageUrlList":[],"mediaType":null,"favoriteCount":12,"viewCount":34,"isFavorited":true,"recommendList":null\(extra)}
        """
    }
}
