import ComposableArchitecture
import Domain
import Foundation

/// 상세의 카드 목록 섹션에서 "더보기"를 누르면 열리는 2열 목록 화면 (D-7)
///
/// 상세가 이미 받은 목록을 그대로 보여 주고 다시 요청하지 않는다. 화면을 쌓는 일은 상세를 연 쪽의 스택
/// (탭 공통 또는 검색)이 한다. 카드를 누르면 `delegate(.popupSelected)`로 알리고, 상위 화면이 그 상세를 쌓는다.
@Reducer
public struct PopupCollectionFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        public let kind: PopupCollectionKind
        /// 서버가 준 순서 그대로다. 같은 팝업이 두 번 오면 처음 것만 남긴다(목록 셀 id가 겹치면 PopPangListKit이 assertion을 낸다).
        public let popups: [Popup]

        public init(kind: PopupCollectionKind, popups: [Popup]) {
            self.kind = kind
            var seen = Set<String>()
            self.popups = popups.filter { seen.insert($0.popupUuid).inserted }
        }
    }

    public enum Action: Equatable, Sendable {
        case popupTapped(popupUuid: String)
        case delegate(Delegate)

        public enum Delegate: Equatable, Sendable {
            /// 그 팝업 상세를 쌓아 달라는 뜻이다.
            case popupSelected(popupUuid: String)
        }
    }

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { _, action in
            switch action {
            case .popupTapped(let popupUuid):
                return .send(.delegate(.popupSelected(popupUuid: popupUuid)))

            case .delegate:
                return .none
            }
        }
    }
}
