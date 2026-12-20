import ComposableArchitecture
import Domain
import Foundation
import Testing
@testable import SearchFeature

@MainActor
struct SearchFeatureTests {
    @Test("입력하다 만 글자는 결과가 나와도 최근 검색어에 저장하지 않는다")
    func incompleteHangulIsNotSaved() async {
        let clock = TestClock()
        let recents = LockIsolated<[String]>([])
        let store = makeStore(clock: clock, recents: recents) { _ in [.fixture()] }

        await store.send(.searchTextChanged("ㄱ"))
        await clock.advance(by: .seconds(5))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(store.state.searchPopupList == [.fixture()])
        #expect(recents.value.isEmpty)
    }

    @Test("결과를 받고 0.5초 동안 더 입력하지 않으면 최근 검색어에 저장한다")
    func settledKeywordIsSaved() async {
        let clock = TestClock()
        let recents = LockIsolated<[String]>([])
        let store = makeStore(clock: clock, recents: recents) { _ in [.fixture()] }

        await store.send(.searchTextChanged("성수 "))
        await clock.advance(by: .milliseconds(1_299))
        #expect(recents.value.isEmpty)

        await clock.advance(by: .milliseconds(1))
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(recents.value == ["성수"])
        #expect(store.state.recentKeywords == ["성수"])
    }

    @Test("결과를 받고 0.5초 안에 다시 입력하면 앞 검색어를 저장하지 않는다")
    func typingAgainCancelsSave() async {
        let clock = TestClock()
        let recents = LockIsolated<[String]>([])
        let store = makeStore(clock: clock, recents: recents) { _ in [.fixture()] }

        await store.send(.searchTextChanged("카페"))
        await clock.advance(by: .milliseconds(1_200))
        await store.send(.searchTextChanged("전시"))
        await clock.advance(by: .seconds(5))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(recents.value == ["전시"])
    }

    @Test("쉬었다가 이어서 입력하면 자동 저장한 앞부분을 새 검색어로 바꾼다")
    func continuedTypingReplacesAutoSavedKeyword() async {
        let clock = TestClock()
        let recents = LockIsolated<[String]>(["우주"])
        let store = makeStore(clock: clock, recents: recents) { _ in [.fixture()] }

        for text in ["서", "성수", "성수동"] {
            await store.send(.searchTextChanged(text))
            await clock.advance(by: .seconds(5))
        }
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(recents.value == ["성수동", "우주"])
    }

    @Test("예전에 저장한 검색어는 이어서 입력해도 지우지 않는다")
    func continuedTypingKeepsOlderKeyword() async {
        let clock = TestClock()
        let recents = LockIsolated<[String]>(["성수"])
        let store = makeStore(clock: clock, recents: recents) { _ in [.fixture()] }

        for text in ["성수", "성수동"] {
            await store.send(.searchTextChanged(text))
            await clock.advance(by: .seconds(5))
        }
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(recents.value == ["성수동", "성수"])
    }

    @Test("결과가 없으면 자동으로 저장하지 않고, 완료를 누르면 바로 저장한다")
    func emptyResultIsSavedOnlyOnSubmit() async {
        let clock = TestClock()
        let recents = LockIsolated<[String]>([])
        let store = makeStore(clock: clock, recents: recents) { _ in [] }

        await store.send(.searchTextChanged("우주정거자"))
        await clock.advance(by: .seconds(5))
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(recents.value.isEmpty)

        await store.send(.searchSubmitted)
        #expect(recents.value == ["우주정거자"])
    }

    @Test("결과 팝업을 열면 그 팝업을 찾은 검색어를 바로 저장한다")
    func openingPopupSavesSearchedKeyword() async {
        let clock = TestClock()
        let recents = LockIsolated<[String]>([])
        let store = makeStore(clock: clock, recents: recents) { _ in [.fixture()] }

        await store.send(.searchTextChanged("성수"))
        await clock.advance(by: .milliseconds(800))
        await store.receive(\.searchResponse)
        await store.send(.searchTextChanged("성수ㄷ"))
        await store.send(.popupSelected(.fixture()))
        #expect(recents.value == ["성수"])

        await store.send(.dismissTapped)
        await store.finish()
        await store.skipReceivedActions(strict: false)
    }

    @Test("결과 없음 문구는 검색에 성공했고 결과가 없을 때만 보인다")
    func emptyResultTextShowsOnlyAfterSuccessfulSearch() async {
        struct SearchError: Error {}
        let clock = TestClock()
        let store = makeStore(clock: clock, recents: LockIsolated([])) { text in
            if text == "실패" { throw SearchError() }
            return []
        }

        await store.send(.searchTextChanged("성수"))
        #expect(store.state.showsEmptyResult == false)
        await clock.advance(by: .seconds(1))
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(store.state.showsEmptyResult)

        await store.send(.searchTextChanged("실패"))
        #expect(store.state.showsEmptyResult == false)
        await clock.advance(by: .seconds(1))
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(store.state.errorMessage != nil)
        #expect(store.state.showsEmptyResult == false)
    }

    private func makeStore(
        clock: TestClock<Duration>,
        recents: LockIsolated<[String]>,
        searchPopups: @escaping @Sendable (String) async throws -> [Popup]
    ) -> TestStoreOf<SearchFeature> {
        let store = TestStore(initialState: SearchFeature.State()) {
            SearchFeature()
        } withDependencies: {
            $0.continuousClock = clock
            $0.searchFeatureClient = .mock(recents: recents, searchPopups: searchPopups)
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        return store
    }
}

private extension SearchFeatureClient {
    /// 앱과 같은 순서로 저장한다. 새 검색어를 맨 앞에 두고, 이미 있으면 앞으로 옮긴다.
    static func mock(
        recents: LockIsolated<[String]>,
        searchPopups: @escaping @Sendable (String) async throws -> [Popup]
    ) -> Self {
        Self(
            loadRecentKeywords: { recents.value },
            addRecentKeyword: { keyword in
                recents.withValue {
                    $0.removeAll { $0 == keyword }
                    $0.insert(keyword, at: 0)
                }
            },
            removeRecentKeyword: { keyword in
                recents.withValue { $0.removeAll { $0 == keyword } }
            },
            searchPopups: searchPopups
        )
    }
}

private extension Popup {
    static func fixture() -> Popup {
        Popup(
            popupUuid: "popup-1",
            name: "성수 팝업",
            startDate: Date(timeIntervalSince1970: 1_790_000_000),
            endDate: Date(timeIntervalSince1970: 1_790_300_000),
            openTime: "10:00",
            closeTime: "20:00",
            address: "서울 성동구",
            roadAddress: "서울 성동구",
            region: "서울",
            latitude: 37.5,
            longitude: 127.0,
            instaPostId: nil,
            instaPostUrl: nil,
            captionSummary: "",
            imageUrlList: [],
            mediaType: .image,
            favoriteCount: 0,
            viewCount: 0,
            isFavorited: false,
            recommendList: []
        )
    }
}
