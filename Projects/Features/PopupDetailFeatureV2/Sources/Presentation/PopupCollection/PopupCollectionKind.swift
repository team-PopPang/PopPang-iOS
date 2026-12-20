import Foundation

/// 상세 화면 아래 카드 목록의 종류. 더보기 목록 화면의 제목도 이 값으로 정한다.
public enum PopupCollectionKind: Equatable, Hashable, Sendable {
    /// 이런 팝업은 어때요? (관련 팝업)
    case related
    /// 이 근처 다른 팝업
    case nearby
}
