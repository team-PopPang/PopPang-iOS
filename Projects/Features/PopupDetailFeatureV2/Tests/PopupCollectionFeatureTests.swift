import ComposableArchitecture
import Domain
import Foundation
import Testing
@testable import PopupDetailFeatureV2

@MainActor
struct PopupCollectionFeatureTests {
    @Test("카드를 누르면 그 팝업을 상위 화면에 알린다")
    func popupTappedSendsDelegate() async {
        let store = TestStore(initialState: PopupCollectionFeature.State(kind: .nearby, popups: [.popupMock, .popupMock2])) {
            PopupCollectionFeature()
        }

        await store.send(.popupTapped(popupUuid: Popup.popupMock2.popupUuid))
        await store.receive(\.delegate, .popupSelected(popupUuid: Popup.popupMock2.popupUuid))
    }

    @Test("서버가 준 순서를 그대로 두고, 같은 팝업이 두 번 오면 처음 것만 남긴다")
    func keepsOrderAndRemovesDuplicates() {
        let state = PopupCollectionFeature.State(kind: .related, popups: [.popupMock2, .popupMock, .popupMock2])

        #expect(state.kind == .related)
        #expect(state.popups.map(\.popupUuid) == [Popup.popupMock2.popupUuid, Popup.popupMock.popupUuid])
    }
}
