import ComposableArchitecture
import Domain
import Foundation

@Reducer
public struct SearchFeature {
    @ObservableState
    public struct State: Equatable, Identifiable {
        public let id = UUID()
        public let nickname: String
        public var searchText = ""
        public var recentKeywords: [String] = []
        public var searchPopupList: [Popup] = []
        public var isLoading = false
        public var errorMessage: String?
        /// `searchPopupList`를 찾은 검색어. 아직 검색에 성공하지 않았으면 nil이다.
        var searchedText: String?
        /// 입력이 멈춰 자동으로 저장한 검색어. 이어서 입력한 검색어를 저장할 때 지워, 입력 조각이 쌓이지 않게 한다.
        var autoSavedKeyword: String?

        /// 지금 입력한 글자로 검색을 마쳤는데 결과가 없을 때만 참이다. 검색 전·검색 중·실패는 결과 없음이 아니다.
        var showsEmptyResult: Bool {
            searchPopupList.isEmpty
                && searchText.isEmpty == false
                && searchedText == searchText
                && isLoading == false
                && errorMessage == nil
        }

        public init(nickname: String = "홍길동") {
            self.nickname = nickname
        }

        public static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.nickname == rhs.nickname
                && lhs.searchText == rhs.searchText
                && lhs.recentKeywords == rhs.recentKeywords
                && lhs.searchPopupList == rhs.searchPopupList
                && lhs.isLoading == rhs.isLoading
                && lhs.errorMessage == rhs.errorMessage
                && lhs.searchedText == rhs.searchedText
                && lhs.autoSavedKeyword == rhs.autoSavedKeyword
        }
    }

    public enum Action {
        case onAppear
        case dismissTapped
        case popupSelected(Popup)
        case searchTextChanged(String)
        /// 키보드의 완료를 눌렀다.
        case searchSubmitted
        /// 결과를 받은 뒤 `keywordSaveDelay` 동안 더 입력하지 않았다.
        case searchSettled(String)
        case recentKeywordTapped(String)
        case recentKeywordRemoved(String)
        case recentKeywordsLoaded([String])
        case loadingChanged(Bool)
        case searchResponse(searchText: String, Result<[Popup], Error>)
        case delegate(Delegate)

        public enum Delegate: Equatable {
            case dismiss
            case popupSelected(Popup)
        }
    }

    @Dependency(\.searchFeatureClient) private var searchFeatureClient: SearchFeatureClient
    @Dependency(\.continuousClock) private var clock

    private enum CancelID {
        case search
    }

    /// 입력이 이만큼 멈추면 자동으로 검색한다.
    static let searchDebounce: Duration = .milliseconds(800)
    /// 자동 검색 결과를 받은 뒤 이만큼 더 입력하지 않으면 검색을 마친 것으로 보고 검색어를 저장한다.
    static let keywordSaveDelay: Duration = .milliseconds(500)

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .onAppear:
                state.recentKeywords = searchFeatureClient.loadRecentKeywords()
                return .none

            case .dismissTapped:
                state.isLoading = false
                return .merge(
                    .cancel(id: CancelID.search),
                    .send(.delegate(.dismiss))
                )

            case .popupSelected(let popup):
                // 다음 글자를 입력하던 중이면 입력란의 글자와 목록의 검색어가 다르다. 이 팝업을 찾은 검색어를 저장한다.
                if let searchedText = state.searchedText {
                    saveKeyword(searchedText, isAutomatic: false, state: &state)
                }
                return .send(.delegate(.popupSelected(popup)))

            case .searchTextChanged(let searchText):
                
                // 검색어가 같으면 무시
                guard state.searchText != searchText else {
                    return .none
                }
                
                state.searchText = searchText

                guard searchText.isEmpty == false else {
                    state.searchPopupList = []
                    state.searchedText = nil
                    state.autoSavedKeyword = nil
                    state.errorMessage = nil
                    state.isLoading = false
                    return .cancel(id: CancelID.search)
                }

                state.isLoading = false
                state.errorMessage = nil
                return search(
                    searchText: searchText,
                    savesKeywordWhenSettled: true,
                    startsLoadingAfterDebounce: true
                )

            case .searchSubmitted:
                saveKeyword(state.searchText, isAutomatic: false, state: &state)
                return .none

            case .searchSettled(let searchText):
                saveKeyword(searchText, isAutomatic: true, state: &state)
                return .none

            case .recentKeywordTapped(let keyword):
                state.searchText = keyword
                state.autoSavedKeyword = nil
                state.isLoading = true
                state.errorMessage = nil
                return search(
                    searchText: keyword,
                    savesKeywordWhenSettled: false,
                    startsLoadingAfterDebounce: false
                )

            case .recentKeywordRemoved(let keyword):
                searchFeatureClient.removeRecentKeyword(keyword)
                state.recentKeywords = searchFeatureClient.loadRecentKeywords()
                return .none

            case .recentKeywordsLoaded(let recentKeywords):
                state.recentKeywords = recentKeywords
                return .none

            case .loadingChanged(let isLoading):
                state.isLoading = isLoading
                return .none

            case .searchResponse(let searchText, .success(let popups)):
                state.searchPopupList = popups
                state.searchedText = searchText
                state.errorMessage = nil
                state.isLoading = false
                return .none

            case .searchResponse(_, .failure):
                state.searchPopupList = []
                state.searchedText = nil
                // 다시 로그인해야 하는 실패도 결과가 없는 것처럼 보이지 않게 같은 안내를 보여 준다.
                // 그때는 곧이어 앱이 로그인 화면으로 보낸다.
                state.errorMessage = String(localized: "검색하지 못했어요. 잠시 후 다시 시도해 주세요.", bundle: .module)
                state.isLoading = false
                return .none

            case .delegate:
                return .none
            }
        }
    }
}

private extension SearchFeature {
    /// 검색을 마쳤다고 볼 수 있을 때만 부른다. 완료를 누르거나, 결과를 열거나, 결과를 받고 더 입력하지 않았을 때다.
    func saveKeyword(_ text: String, isAutomatic: Bool, state: inout State) {
        let keyword = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard keyword.isEmpty == false else { return }

        let previous = state.autoSavedKeyword
        if let previous, keyword.continuesTyping(from: previous) {
            searchFeatureClient.removeRecentKeyword(previous)
        }

        // 예전부터 있던 검색어는 자동 저장으로 보지 않는다. 이어서 입력해도 지우지 않는다.
        let isNew = searchFeatureClient.loadRecentKeywords().contains(keyword) == false
        state.autoSavedKeyword = isAutomatic && (isNew || keyword == previous) ? keyword : nil

        searchFeatureClient.addRecentKeyword(keyword)
        state.recentKeywords = searchFeatureClient.loadRecentKeywords()
    }

    func search(
        searchText: String,
        savesKeywordWhenSettled: Bool,
        startsLoadingAfterDebounce: Bool
    ) -> Effect<Action> {
        let searchFeatureClient = searchFeatureClient
        let clock = clock

        return .run { send in
            do {
                // debounce
                try await clock.sleep(for: Self.searchDebounce)
                try Task.checkCancellation()

                if startsLoadingAfterDebounce {
                    await send(.loadingChanged(true))
                }

                let popups = try await searchFeatureClient.searchPopups(searchText)
                try Task.checkCancellation()

                await send(.searchResponse(searchText: searchText, .success(popups)))

                // 결과가 없거나 "ㄱ"처럼 글자가 덜 만들어진 검색어는 입력하던 중으로 보고 자동으로 저장하지 않는다.
                guard savesKeywordWhenSettled,
                      popups.isEmpty == false,
                      searchText.hasIncompleteHangul == false
                else { return }
                // 그사이 다시 입력하면 이 요청이 취소되어 저장하지 않는다.
                try await clock.sleep(for: Self.keywordSaveDelay)
                await send(.searchSettled(searchText))
            } catch is CancellationError {
            } catch {
                await send(.searchResponse(searchText: searchText, .failure(error)))
            }
        }
        .cancellable(id: CancelID.search, cancelInFlight: true)
    }
}

private extension String {
    /// 자음이나 모음만 있는 글자("ㄱ", "성ㅅ")가 있는지
    var hasIncompleteHangul: Bool {
        unicodeScalars.contains { (0x3131...0x318E).contains($0.value) }
    }

    /// `previous`에 이어서 입력한 검색어인지. 자모로 풀어 비교해 "서"에서 "성수"로 이어진 입력도 찾는다.
    func continuesTyping(from previous: String) -> Bool {
        let current = Array(decomposedStringWithCanonicalMapping.unicodeScalars)
        let previous = Array(previous.decomposedStringWithCanonicalMapping.unicodeScalars)
        return current.count > previous.count && current.starts(with: previous)
    }
}
