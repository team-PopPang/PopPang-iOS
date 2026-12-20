import ComposableArchitecture
import Core
import Domain
import Testing
@testable import MainTabFeature

@MainActor
struct MainTabFeatureTests {
    @Test("HomeFeature의 검색 요청을 MainTabFeature가 SearchFeature presentation으로 연다")
    func presentsSearchFromHomeDelegate() async {
        let store = TestStore(initialState: MainTabFeature.State(session: makeSession())) {
            MainTabFeature()
        }
        store.exhaustivity = .off

        await store.send(.home(.delegate(.searchTapped)))

        guard case let .search(searchState)? = store.state.core.destination else {
            Issue.record("search destination should be presented")
            return
        }

        #expect(searchState.userUuid == "user-1")
        #expect(searchState.search.nickname == "팝팡")
    }

    @Test("HomeFeature의 팝업 제보 요청을 MainTabFeature가 RN presentation으로 연다")
    func presentsPopupRequestFromHomeDelegate() async {
        let store = TestStore(initialState: MainTabFeature.State(session: makeSession())) {
            MainTabFeature()
        }
        store.exhaustivity = .off

        await store.send(.home(.delegate(.popupRequestTapped)))

        guard case let .popupRequest(popupRequestState)? = store.state.core.destination else {
            Issue.record("popup request destination should be presented")
            return
        }

        #expect(popupRequestState.screen == .popupRequest)
        #expect(popupRequestState.userUuid == "user-1")
    }

    @Test("SearchFeature가 dismiss delegate를 보내면 MainTabFeature가 presentation을 닫는다")
    func clearsSearchDestinationWhenDismissed() async {
        var initialState = MainTabFeature.State(session: makeSession())
        initialState.core.destination = .search(
            .init(
                userUuid: "user-1",
                nickname: "팝팡"
            )
        )

        let store = TestStore(initialState: initialState) {
            MainTabFeature()
        }

        await store.send(.destination(.presented(.search(.delegate(.dismiss)))))

        await store.receive(\.searchDismissTeardownCompleted) {
            $0.core.destination = nil
        }
    }

    @Test("SearchDestinationFeature가 팝업 선택 intent를 받으면 MainTabFeature 내부 상세 path를 연다")
    func searchDestinationPushesPopupDetail() async {
        let popup = Popup.popupMock
        let store = TestStore(
            initialState: SearchDestinationFeature.State(
                userUuid: "user-1",
                nickname: "팝팡"
            )
        ) {
            SearchDestinationFeature()
        }

        await store.send(.search(.delegate(.popupSelected(popup)))) {
            // 상세 화면은 popupUuid만 받아 직접 불러온다.
            $0.path.append(
                .popupDetail(
                    .init(
                        popupUuid: popup.popupUuid,
                        isAdmin: false,
                        hidesSystemTabBar: true
                    )
                )
            )
        }
    }

    @Test("S04 탭에서 팝업을 고르면 상세 화면에 popupUuid만 넘겨 연다")
    func tabPopupSelectionPushesDetailWithPopupUuid() async {
        let popup = Popup.popupMock
        let store = TestStore(initialState: MainTabFeature.State(session: makeSession())) {
            MainTabFeature()
        }
        store.exhaustivity = .off

        await store.send(.home(.delegate(.popupSelected(popup))))

        guard case let .popupDetail(detailState)? = store.state.core.path.last else {
            Issue.record("popup detail path should be pushed")
            return
        }
        #expect(detailState.content.popupUuid == popup.popupUuid)
    }

    @Test("링크로 받은 팝업의 상세 화면을 연다")
    func popupLinkPushesPopupDetail() async {
        let store = TestStore(initialState: MainTabFeature.State(session: makeSession())) {
            MainTabFeature()
        }

        await store.send(.popupLinkOpened(popupUuid: "popup-1")) {
            $0.core.path.append(.popupDetail(.init(popupUuid: "popup-1", isAdmin: false)))
        }
    }

    @Test("같은 팝업 상세가 맨 위에 있으면 링크를 다시 열어도 쌓지 않고, 다른 팝업이면 쌓는다")
    func popupLinkDoesNotStackSamePopup() async {
        var initialState = MainTabFeature.State(session: makeSession())
        initialState.core.path.append(.popupDetail(.init(popupUuid: "popup-1", isAdmin: false)))
        let store = TestStore(initialState: initialState) {
            MainTabFeature()
        }

        await store.send(.popupLinkOpened(popupUuid: "popup-1"))
        await store.send(.popupLinkOpened(popupUuid: "popup-2")) {
            $0.core.path.append(.popupDetail(.init(popupUuid: "popup-2", isAdmin: false)))
        }
    }

    @Test("검색 화면이 떠 있으면 상세 화면을 쌓고 검색을 닫는다")
    func popupLinkDismissesSearch() async {
        var initialState = MainTabFeature.State(session: makeSession())
        initialState.core.destination = .search(
            .init(
                userUuid: "user-1",
                nickname: "팝팡"
            )
        )
        let store = TestStore(initialState: initialState) {
            MainTabFeature()
        }

        await store.send(.popupLinkOpened(popupUuid: "popup-1")) {
            $0.core.path.append(.popupDetail(.init(popupUuid: "popup-1", isAdmin: false)))
        }
        await store.receive(\.searchDismissTeardownCompleted) {
            $0.core.destination = nil
        }
    }

    @Test("팝업 제보 화면이 떠 있으면 닫고 상세 화면을 연다")
    func popupLinkDismissesPopupRequest() async {
        var initialState = MainTabFeature.State(session: makeSession())
        initialState.core.destination = .popupRequest(
            .init(screen: .popupRequest, userUuid: "user-1")
        )
        let store = TestStore(initialState: initialState) {
            MainTabFeature()
        }

        await store.send(.popupLinkOpened(popupUuid: "popup-1")) {
            $0.core.destination = nil
            $0.core.path.append(.popupDetail(.init(popupUuid: "popup-1", isAdmin: false)))
        }
    }

    @Test("로그아웃하는 중에는 링크를 열지 않는다")
    func popupLinkIsIgnoredWhileLoggingOut() async {
        var initialState = MainTabFeature.State(session: makeSession())
        initialState.isLoggingOut = true
        let store = TestStore(initialState: initialState) {
            MainTabFeature()
        }

        await store.send(.popupLinkOpened(popupUuid: "popup-1"))
    }

    @Test("프로필 이름 변경을 HomeFeature에 전달하고 설정 화면을 닫는다")
    func updatesHomeNicknameAndDismissesProfileSetting() async {
        let session = makeSession()
        var initialState = MainTabFeature.State(session: session)
        initialState.core.path.append(.profileSetting(.init(user: initialState.core.user)))
        guard let id = initialState.core.path.ids.last else {
            Issue.record("profile setting path should be appended")
            return
        }
        let store = TestStore(initialState: initialState) {
            MainTabFeature()
        }

        await store.send(
            .path(.element(id: id, action: .profileSetting(.delegate(.nicknameUpdated("새 팝팡")))))
        ) {
            $0.core.path.pop(from: id)
            $0.core.user.nickname = "새 팝팡"
            $0.core.home.nickname = "새 팝팡"
            $0.core.profile.nickname = "새 팝팡"
            $0.$session.withLock { $0.user?.nickname = "새 팝팡" }
        }
    }

    @Test("로그아웃 전에 MainTab navigation 상태를 정리한다")
    func clearsNavigationBeforeForwardingLogout() async {
        var initialState = MainTabFeature.State(session: makeSession())
        initialState.core.destination = .popupRequest(
            .init(screen: .popupRequest, userUuid: "user-1")
        )
        initialState.core.path.append(.profileSetting(.init(user: initialState.core.user)))
        guard let id = initialState.core.path.ids.last else {
            Issue.record("profile setting path should be appended")
            return
        }
        let store = TestStore(initialState: initialState) {
            MainTabFeature()
        }

        await store.send(
            .path(.element(id: id, action: .profileSetting(.delegate(.logoutRequested))))
        )

        await store.receive(\.logoutNavigationTeardownRequested) {
            $0.isLoggingOut = true
            $0.core.destination = nil
            $0.core.path = StackState()
        }
        await store.receive(\.logoutNavigationTeardownCompleted)
        await store.receive(\.delegate)
    }

    // MARK: - 팝업 상세 v2: 더보기 목록과 카드 이동

    @Test("상세 래퍼가 상세의 카드 선택 · 더보기 · 리뷰 · 비활성화 알림을 화면 전환 요청으로 바꾼다")
    func popupDetailDestinationMapsContentDelegates() async {
        let popup = Popup.popupMock
        let store = TestStore(
            initialState: PopupDetailDestinationFeature.State(popupUuid: "popup-1", isAdmin: false)
        ) {
            PopupDetailDestinationFeature()
        }

        await store.send(.content(.delegate(.popupSelected(popupUuid: popup.popupUuid))))
        await store.receive(\.delegate, .pushPopupDetail(popupUuid: popup.popupUuid))

        await store.send(.content(.delegate(.moreTapped(kind: .nearby, popups: [popup]))))
        await store.receive(\.delegate, .showPopupCollection(kind: .nearby, popups: [popup]))

        await store.send(.content(.delegate(.reviewsTapped([]))))
        await store.receive(\.delegate, .showReviews([]))

        await store.send(.content(.delegate(.deactivated)))
        await store.receive(\.delegate, .close)
    }

    @Test("탭 공통 스택: 상세의 더보기 요청이 목록 화면을 쌓는다")
    func tabStackPushesPopupCollection() async {
        let popup = Popup.popupMock
        let (store, detailID) = makeTabStoreWithDetail()

        await store.send(
            .path(.element(id: detailID, action: .popupDetail(.delegate(
                .showPopupCollection(kind: .related, popups: [popup])
            ))))
        )

        #expect(store.state.core.path.count == 2)
        guard case let .popupCollection(collectionState)? = store.state.core.path.last else {
            Issue.record("popup collection path should be pushed")
            return
        }
        #expect(collectionState == .init(kind: .related, popups: [popup]))
    }

    @Test("탭 공통 스택: 목록 화면에서 카드를 고르면 그 상세를 쌓는다")
    func tabStackPushesDetailFromCollection() async {
        let popup = Popup.popupMock2
        var initialState = MainTabFeature.State(session: makeSession())
        initialState.core.path.append(.popupCollection(.init(kind: .nearby, popups: [popup])))
        guard let collectionID = initialState.core.path.ids.last else {
            Issue.record("popup collection path should be appended")
            return
        }
        let store = TestStore(initialState: initialState) {
            MainTabFeature()
        }
        store.exhaustivity = .off

        await store.send(
            .path(.element(id: collectionID, action: .popupCollection(.delegate(
                .popupSelected(popupUuid: popup.popupUuid)
            ))))
        )

        #expect(store.state.core.path.count == 2)
        guard case let .popupDetail(detailState)? = store.state.core.path.last else {
            Issue.record("popup detail path should be pushed")
            return
        }
        #expect(detailState.content.popupUuid == popup.popupUuid)
        #expect(detailState.hidesSystemTabBar == false)
    }

    @Test("탭 공통 스택: 상세가 비활성화를 알리면 상세를 닫는다")
    func tabStackClosesDetailWhenDeactivated() async {
        let (store, detailID) = makeTabStoreWithDetail()

        await store.send(.path(.element(id: detailID, action: .popupDetail(.content(.delegate(.deactivated))))))
        await store.receive(\.path)

        #expect(store.state.core.path.isEmpty)
    }

    @Test("검색 스택: 상세의 더보기 요청이 검색 스택에 목록 화면을 쌓는다")
    func searchStackPushesPopupCollection() async {
        let popup = Popup.popupMock
        let (store, detailID) = makeSearchStoreWithDetail()

        await store.send(
            .path(.element(id: detailID, action: .popupDetail(.delegate(
                .showPopupCollection(kind: .nearby, popups: [popup])
            ))))
        )

        #expect(store.state.path.count == 2)
        guard case let .popupCollection(collectionState)? = store.state.path.last else {
            Issue.record("popup collection path should be pushed")
            return
        }
        #expect(collectionState == .init(kind: .nearby, popups: [popup]))
    }

    @Test("검색 스택: 목록 화면에서 카드를 고르면 탭바를 숨긴 상세를 쌓는다")
    func searchStackPushesDetailFromCollection() async {
        let popup = Popup.popupMock2
        var initialState = SearchDestinationFeature.State(userUuid: "user-1", nickname: "팝팡")
        initialState.path.append(.popupCollection(.init(kind: .related, popups: [popup])))
        guard let collectionID = initialState.path.ids.last else {
            Issue.record("popup collection path should be appended")
            return
        }
        let store = TestStore(initialState: initialState) {
            SearchDestinationFeature()
        }
        store.exhaustivity = .off

        await store.send(
            .path(.element(id: collectionID, action: .popupCollection(.delegate(
                .popupSelected(popupUuid: popup.popupUuid)
            ))))
        )

        #expect(store.state.path.count == 2)
        guard case let .popupDetail(detailState)? = store.state.path.last else {
            Issue.record("popup detail path should be pushed")
            return
        }
        #expect(detailState.content.popupUuid == popup.popupUuid)
        #expect(detailState.hidesSystemTabBar)
    }

    @Test("검색 스택: 상세가 비활성화를 알리면 상세를 닫는다")
    func searchStackClosesDetailWhenDeactivated() async {
        let (store, detailID) = makeSearchStoreWithDetail()

        await store.send(.path(.element(id: detailID, action: .popupDetail(.content(.delegate(.deactivated))))))
        await store.receive(\.path)

        #expect(store.state.path.isEmpty)
    }
}

// MARK: - 상세가 쌓인 스택 만들기

@MainActor
private func makeTabStoreWithDetail() -> (TestStoreOf<MainTabFeature>, StackElementID) {
    var initialState = MainTabFeature.State(session: makeSession())
    initialState.core.path.append(.popupDetail(.init(popupUuid: "popup-1", isAdmin: false)))
    let id = initialState.core.path.ids.last!
    let store = TestStore(initialState: initialState) {
        MainTabFeature()
    }
    // 상세 화면 effect(불러오기)는 이 테스트의 관심 밖이라 스택 변화만 본다.
    store.exhaustivity = .off
    return (store, id)
}

@MainActor
private func makeSearchStoreWithDetail() -> (TestStoreOf<SearchDestinationFeature>, StackElementID) {
    var initialState = SearchDestinationFeature.State(userUuid: "user-1", nickname: "팝팡")
    initialState.path.append(
        .popupDetail(.init(popupUuid: "popup-1", isAdmin: false, hidesSystemTabBar: true))
    )
    let id = initialState.path.ids.last!
    let store = TestStore(initialState: initialState) {
        SearchDestinationFeature()
    }
    store.exhaustivity = .off
    return (store, id)
}

private func makeSession() -> Shared<UserSession> {
    Shared(value:
        UserSession(
            user: User(
                userUuid: "user-1",
                provider: nil,
                email: nil,
                nickname: "팝팡",
                role: .member,
                isAlerted: false
            )
        )
    )
}
