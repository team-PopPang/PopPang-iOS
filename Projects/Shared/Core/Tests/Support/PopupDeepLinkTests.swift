import Foundation
import Testing
@testable import Core

struct PopupDeepLinkTests {
    private let popupUuid = "0f8fad5b-d9cb-469f-a165-70867728950e"

    @Test("카카오 링크와 웹 링크에서 팝업 UUID를 꺼낸다", arguments: [
        "kakao1234://kakaolink?popupUuid=0f8fad5b-d9cb-469f-a165-70867728950e",
        "kakao1234://kakaolink?popupId=0f8fad5b-d9cb-469f-a165-70867728950e",
        "https://poppang.co.kr/popup/0f8fad5b-d9cb-469f-a165-70867728950e",
        "https://poppang.co.kr/popup/0f8fad5b-d9cb-469f-a165-70867728950e/?utm_source=kakao",
        "https://poppang.co.kr/store/detail?popupUuid=0f8fad5b-d9cb-469f-a165-70867728950e",
    ])
    func readsPopupUuid(urlString: String) throws {
        let url = try #require(URL(string: urlString))

        #expect(PopupDeepLink.popupUuid(from: url) == popupUuid)
    }

    @Test("두 키가 함께 오면 popupUuid를 먼저 읽고, 비어 있으면 popupId를 읽는다")
    func prefersPopupUuidKey() throws {
        let both = try #require(URL(string: "kakao1234://kakaolink?popupId=old-1&popupUuid=new-1"))
        let emptyUuid = try #require(URL(string: "kakao1234://kakaolink?popupUuid=&popupId=old-1"))

        #expect(PopupDeepLink.popupUuid(from: both) == "new-1")
        #expect(PopupDeepLink.popupUuid(from: emptyUuid) == "old-1")
    }

    @Test("팝업 상세 링크가 아니거나 값이 잘못되면 nil을 준다", arguments: [
        "kakao1234://kakaolink",
        "kakao1234://kakaolink?popupUuid=",
        "kakao1234://kakaolink?popupUuid=..%2Fme",
        "kakao1234://oauth?code=abc",
        "https://poppang.co.kr/popup/",
        "https://poppang.co.kr/popup/a/b",
        "https://poppang.co.kr/store/detail",
        "https://poppang.co.kr/share/new-1",
        "https://example.com/popup/new-1",
        "http://poppang.co.kr/popup/new-1",
    ])
    func rejectsOtherLinks(urlString: String) throws {
        let url = try #require(URL(string: urlString))

        #expect(PopupDeepLink.popupUuid(from: url) == nil)
    }

    @Test("공유 값은 Android에 popupUuid를, iOS에 popupUuid와 예전 키를 함께 넣는다")
    func buildsExecutionParams() {
        #expect(PopupDeepLink.androidExecutionParams(popupUuid: "new-1") == ["popupUuid": "new-1"])
        #expect(
            PopupDeepLink.iosExecutionParams(popupUuid: "new-1")
                == ["popupUuid": "new-1", "popupId": "new-1"]
        )
    }
}
