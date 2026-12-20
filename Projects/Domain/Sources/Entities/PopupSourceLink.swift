import Foundation

/// 팝업 정보를 모은 곳의 링크
///
/// 상세 응답의 게시물 링크(`instaPostUrl`, 없으면 `instaPostId`) 하나를 받을 때 판별한다.
/// 서버는 X에서 모은 게시물 앞에 `x_`를 붙여 보내므로, 화면은 판별한 결과만 받는다.
public enum PopupSourceLink: Hashable, Sendable {
    case instagram(URL)
    case x(URL)
    case website(URL)

    /// 열 주소
    public var url: URL {
        switch self {
        case .instagram(let url), .x(let url), .website(let url):
            return url
        }
    }
}
