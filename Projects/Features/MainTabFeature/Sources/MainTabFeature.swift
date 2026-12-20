import ComposableArchitecture
import AlertFeature
import CalendarFeatureV2
import Core
import Domain
import FavoritesFeature
import Foundation
import HomeFeatureV2
import MapFeatureV2
import PopupDetailFeatureV2
import PopPangRNFeature
import ProfileFeature
import ReviewFeature
import SearchFeature

public enum MainTab: Hashable, CaseIterable, Sendable {
    case home
    case calendar
    case map
    case favorites
    case profile
    
    var title: String {
        switch self {
        case .home:
            String(localized: "홈", bundle: .module)
        case .calendar:
            String(localized: "캘린더", bundle: .module)
        case .map:
            String(localized: "팝팡지도", bundle: .module)
        case .favorites:
            String(localized: "팝팡", bundle: .module)
        case .profile:
            String(localized: "마이", bundle: .module)
        }
    }
    
    /// 탭바 전용 아이콘(DSKit `Tab/tab_*`). 피그마 "팝팡 리뉴얼 최종" 탭바(2467:10374) 아이콘이다.
    /// 고른 탭은 탭바가 같은 아이콘을 `PPColor.tabSelected`로 칠하므로 선택용 에셋을 따로 두지 않는다.
    /// `favorite`·`favorite_fill`은 찜 하트 버튼이 쓰므로 탭바는 이름을 나눈다.
    var tabImageName: String {
        switch self {
        case .home:
            "tab_home"
        case .calendar:
            "tab_calendar"
        case .map:
            "tab_map"
        case .favorites:
            "tab_favorite"
        case .profile:
            "tab_profile"
        }
    }

}

@Reducer
public struct MainTabFeature {
    @Reducer
    public enum Destination {
        case search(SearchDestinationFeature)
        case popupRequest(PopPangRNFeature)
    }

    @ObservableState
    public struct CoreState: Equatable {
        var user: User
        var selectedTab: MainTab = .home
        var calendar: CalendarFeature.State
        var favorites: FavoritesFeature.State
        var home: HomeFeature.State
        var map: MapFeature.State
        var profile: ProfileFeature.State
        @Presents var destination: Destination.State?
        var path = StackState<Path.State>()

        public init(user: User) {
            self.user = user
            self.calendar = .init()
            self.favorites = .init()
            self.home = .init(user: user)
            self.map = .init()
            self.profile = .init(user: user)
        }

        public static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.user == rhs.user
            && lhs.selectedTab == rhs.selectedTab
            && lhs.calendar == rhs.calendar
            && lhs.favorites == rhs.favorites
            && lhs.home == rhs.home
            && lhs.map == rhs.map
            && lhs.profile == rhs.profile
            && destinationsEqual(lhs.destination, rhs.destination)
            && pathsEqual(lhs.path, rhs.path)
        }

        private static func destinationsEqual(
            _ lhs: Destination.State?,
            _ rhs: Destination.State?
        ) -> Bool {
            switch (lhs, rhs) {
            case (.search(let lhsState), .search(let rhsState)):
                lhsState == rhsState
            case (.popupRequest(let lhsState), .popupRequest(let rhsState)):
                lhsState == rhsState
            case (nil, nil):
                true
            default:
                false
            }
        }

        private static func pathsEqual(
            _ lhs: StackState<Path.State>,
            _ rhs: StackState<Path.State>
        ) -> Bool {
            lhs.ids == rhs.ids
            && zip(lhs, rhs).allSatisfy(pathStatesEqual)
        }

        private static func pathStatesEqual(
            _ lhs: Path.State,
            _ rhs: Path.State
        ) -> Bool {
            switch (lhs, rhs) {
            case (.popupRequestManagement(let lhsState), .popupRequestManagement(let rhsState)):
                lhsState == rhsState
            case (.homeComingPopupDetail(let lhsState), .homeComingPopupDetail(let rhsState)):
                lhsState == rhsState
            case (.popupDetail(let lhsState), .popupDetail(let rhsState)):
                lhsState == rhsState
            case (.popupCollection(let lhsState), .popupCollection(let rhsState)):
                lhsState == rhsState
            case (.reviewDetail(let lhsState), .reviewDetail(let rhsState)):
                lhsState == rhsState
            case (.alert(let lhsState), .alert(let rhsState)):
                lhsState == rhsState
            case (.profileSetting(let lhsState), .profileSetting(let rhsState)):
                lhsState == rhsState
            case (.notifications(let lhsState), .notifications(let rhsState)):
                lhsState == rhsState
            case (.serviceTerms(let lhsState), .serviceTerms(let rhsState)):
                lhsState == rhsState
            default:
                false
            }
        }
    }
    
    @ObservableState
    public struct State: Equatable {
        @Shared var session: UserSession
        public var core: CoreState
        var isLoggingOut = false
        
        public init(
            session: Shared<UserSession>,
            core: CoreState? = nil
        ) {
            self._session = session
            if let core {
                self.core = core
            } else {
                guard let user = session.wrappedValue.user else {
                    preconditionFailure("MainTabFeature requires a logged in user.")
                }
                self.core = .init(user: user)
            }
        }
        
        public static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.session == rhs.session
            && lhs.core == rhs.core
            && lhs.isLoggingOut == rhs.isLoggingOut
        }
    }
    
    public enum Action {
        case selectedTabChanged(MainTab)
        /// 카카오톡 공유 카드나 웹 링크로 팝업 상세를 연다
        case popupLinkOpened(popupUuid: String)
        case calendar(CalendarFeature.Action)
        case favorites(FavoritesFeature.Action)
        case home(HomeFeature.Action)
        case map(MapFeature.Action)
        case profile(ProfileFeature.Action)
        case destination(PresentationAction<Destination.Action>)
        case path(StackActionOf<Path>)
        case searchDismissTeardownCompleted
        case logoutNavigationTeardownRequested
        case logoutNavigationTeardownCompleted
        case delegate(Delegate)
        
        public enum Delegate: Equatable {
            case logout
        }
    }
    
    @Reducer
    public enum Path {
        case popupRequestManagement(PopPangRNFeature)
        case homeComingPopupDetail(HomeComingPopupDetailDestinationFeature)
        case popupDetail(PopupDetailDestinationFeature)
        case popupCollection(PopupCollectionFeature)
        case reviewDetail(ReviewFeature)
        case alert(AlertFeature)
        case profileSetting(ProfileSettingFeature)
        case notifications(NotificationDestinationFeature)
        case serviceTerms(ServiceTermsDestinationFeature)
    }
    
    public init() {}

    public var body: some ReducerOf<Self> {
        Scope(state: \.core.calendar, action: \.calendar) {
            CalendarFeature()
        }
        Scope(state: \.core.home, action: \.home) {
            HomeFeature()
        }
        Scope(state: \.core.map, action: \.map) {
            MapFeature()
        }
        Scope(state: \.core.favorites, action: \.favorites) {
            FavoritesFeature()
        }
        Scope(state: \.core.profile, action: \.profile) {
            ProfileFeature()
        }
        
        Reduce { state, action in
            switch action {
            case .selectedTabChanged(let tab):
                state.core.selectedTab = tab
                return .none

            case .popupLinkOpened(let popupUuid):
                return openPopupLink(popupUuid: popupUuid, state: &state)
                
            case .home(.delegate(.popupSelected(let popup))):
                appendPopupDetail(popupUuid: popup.popupUuid, state: &state)
                return .none
                
            case .calendar(.delegate(.popupSelected(let popup))):
                appendPopupDetail(popupUuid: popup.popupUuid, state: &state)
                return .none
                
            case .favorites(.delegate(.popupSelected(let popup))):
                appendPopupDetail(popupUuid: popup.popupUuid, state: &state)
                return .none
                
            case .map(.delegate(.popupSelected(let popup))):
                appendPopupDetail(popupUuid: popup.popupUuid, state: &state)
                return .none
                
            case .home(.delegate(.comingPopupsTapped(let popups))):
                state.core.path.append(
                    .homeComingPopupDetail(
                        .init(
                            userUuid: state.core.user.userUuid,
                            popups: popups
                        )
                    )
                )
                return .none
                
            case .home(.delegate(.popupRequestManagementTapped)):
                state.core.path.append(
                    .popupRequestManagement(
                        .init(
                            screen: .popupRequestManagement,
                            userUuid: state.core.user.userUuid
                        )
                    )
                )
                return .none
                
            case .home(.delegate(.alertTapped)):
                state.core.path.append(.alert(.init(user: state.core.user)))
                return .none
                
            case .calendar(.delegate(.alertRequested)):
                state.core.path.append(.alert(.init(user: state.core.user)))
                return .none
                
            case .home(.delegate(.searchTapped)):
                state.core.destination = .search(
                    .init(
                        userUuid: state.core.user.userUuid,
                        nickname: state.core.user.nickname ?? String(localized: "닉네임", bundle: .module)
                    )
                )
                return .none

            case .home(.delegate(.popupRequestTapped)):
                state.core.destination = .popupRequest(
                    .init(
                        screen: .popupRequest,
                        userUuid: state.core.user.userUuid
                    )
                )
                return .none

            case .favorites(.delegate(.browsePopupsRequested)):
                state.core.selectedTab = .home
                return .none
                
            case .favorites(.delegate(.alertRequested)):
                state.core.path.append(.alert(.init(user: state.core.user)))
                return .none
                
            case .profile(.delegate(.alertStatusUpdated(let isAlerted))):
                state.core.user.isAlerted = isAlerted
                state.$session.withLock { $0.user?.isAlerted = isAlerted }
                return .none

            case .profile(.delegate(.profileSettingRequested)):
                state.core.path.append(
                    .profileSetting(.init(user: state.core.user))
                )
                return .none
                
            case .profile(.delegate(.notificationsRequested)):
                state.core.path.append(.notifications(.init()))
                return .none
                
            case .profile(.delegate(.serviceTermsRequested)):
                state.core.path.append(.serviceTerms(.init()))
                return .none
                
            case .profile(.delegate(.alertRequested)):
                state.core.path.append(.alert(.init(user: state.core.user)))
                return .none

            case .destination(.presented(.search(.delegate(.dismiss)))):
                return dismissSearch()

            case .destination(.presented(.popupRequest(.delegate(.dismiss)))):
                state.core.destination = nil
                return .none

            case .searchDismissTeardownCompleted:
                guard case .search = state.core.destination else { return .none }
                state.core.destination = nil
                return .none

            case .logoutNavigationTeardownRequested:
                // Let NavigationStack observe its cleared bindings before AppFeature replaces the root.
                guard !state.isLoggingOut else { return .none }
                state.isLoggingOut = true
                state.core.destination = nil
                state.core.path = StackState()
                return .run { send in
                    await Task.yield()
                    await send(.logoutNavigationTeardownCompleted)
                }

            case .logoutNavigationTeardownCompleted:
                guard state.isLoggingOut else { return .none }
                return .send(.delegate(.logout))
                
            case .home,
                    .calendar,
                    .map,
                    .favorites,
                    .profile:
                return .none
                
            case .path(.element(let id, let action)):
                return reducePathAction(id: id, action: action, state: &state)
                
            case .destination:
                return .none

            case .path:
                return .none

            case .delegate:
                return .none
            }
        }
        .forEach(\.core.path, action: \.path)
        .ifLet(\.core.$destination, action: \.destination)
    }
}

private extension MainTabFeature {
    /// 링크로 받은 팝업의 상세 화면을 연다.
    ///
    /// 검색과 팝업 제보는 fullScreen이라 상세 화면을 가리므로 닫는다. 같은 팝업이 이미 맨 위에 있으면 다시 쌓지 않는다.
    func openPopupLink(popupUuid: String, state: inout State) -> Effect<Action> {
        guard !state.isLoggingOut else { return .none }

        let isAlreadyOnTop = if case .popupDetail(let detail)? = state.core.path.last {
            detail.content.popupUuid == popupUuid
        } else {
            false
        }
        if !isAlreadyOnTop {
            appendPopupDetail(popupUuid: popupUuid, state: &state)
        }

        switch state.core.destination {
        case .search:
            return dismissSearch()
        case .popupRequest:
            state.core.destination = nil
            return .none
        case nil:
            return .none
        }
    }

    /// 검색 view tree가 정리된 뒤 `searchDismissTeardownCompleted`에서 state를 지운다.
    func dismissSearch() -> Effect<Action> {
        .run { send in
            await Task.yield()
            await send(.searchDismissTeardownCompleted)
        }
    }

    /// 상세 화면은 `popupUuid`만 받아 직접 불러온다 (PopupDetail 스펙 D-6).
    func appendPopupDetail(popupUuid: String, state: inout State) {
        state.core.path.append(
            .popupDetail(
                .init(
                    popupUuid: popupUuid,
                    isAdmin: state.core.user.isAdmin
                )
            )
        )
    }
    
    func reducePathAction(
        id: StackElementID,
        action: Path.Action,
        state: inout State
    ) -> Effect<Action> {
        switch action {
        case .popupRequestManagement(.delegate(.pop)):
            state.core.path.pop(from: id)
            return .none
            
        case .homeComingPopupDetail(.delegate(.selectPopup(let popup))):
            appendPopupDetail(popupUuid: popup.popupUuid, state: &state)
            return .none
            
        case .popupDetail(.delegate(.pushPopupDetail(let popupUuid))):
            appendPopupDetail(popupUuid: popupUuid, state: &state)
            return .none

        case let .popupDetail(.delegate(.showPopupCollection(kind, popups))):
            state.core.path.append(.popupCollection(.init(kind: kind, popups: popups)))
            return .none

        case .popupCollection(.delegate(.popupSelected(let popupUuid))):
            appendPopupDetail(popupUuid: popupUuid, state: &state)
            return .none

        case .alert(.delegate(.popupSelected(let popup))):
            appendPopupDetail(popupUuid: popup.popupUuid, state: &state)
            return .none
            
        case .popupDetail(.delegate(.showReviews(let reviews))):
            state.core.path.append(.reviewDetail(.init(reviews: reviews)))
            return .none

        case let .popupDetail(.delegate(.favoriteChanged(popupUuid, isFavorited, favoriteCount))):
            return .send(.home(.favoriteUpdateResponse(
                popupUuid: popupUuid,
                isFavorited: isFavorited,
                favoriteCount: favoriteCount
            )))
            
        case .popupDetail(.delegate(.close)):
            state.core.path.pop(from: id)
            return .none
            
        case .profileSetting(.delegate(.logoutRequested)):
            return .send(.logoutNavigationTeardownRequested)

        case .profileSetting(.delegate(.nicknameUpdated(let nickname))):
            state.core.path.pop(from: id)
            state.core.user.nickname = nickname
            state.core.home.nickname = nickname
            state.core.profile.nickname = nickname
            state.$session.withLock { $0.user?.nickname = nickname }
            return .none

        case .profileSetting(.delegate(.dismiss)):
            state.core.path.pop(from: id)
            return .none
            
        default:
            return .none
        }
    }
}

@Reducer
public struct PopupDetailDestinationFeature {
    @ObservableState
    public struct State: Equatable {
        var content: PopupDetailFeature.State
        let isAdmin: Bool
        let hidesSystemTabBar: Bool

        public init(
            popupUuid: String,
            isAdmin: Bool,
            hidesSystemTabBar: Bool = false
        ) {
            self.content = .init(popupUuid: popupUuid)
            self.isAdmin = isAdmin
            self.hidesSystemTabBar = hidesSystemTabBar
        }
    }
    
    public enum Action: Equatable {
        case content(PopupDetailFeature.Action)
        case delegate(Delegate)
        
        public enum Delegate: Equatable {
            case pushPopupDetail(popupUuid: String)
            /// 상세의 카드 목록 섹션에서 "더보기"를 눌렀다. 상세를 연 스택에 목록 화면을 쌓는다 (D-7).
            case showPopupCollection(kind: PopupCollectionKind, popups: [Popup])
            case showReviews([Review])
            case favoriteChanged(popupUuid: String, isFavorited: Bool, favoriteCount: Int)
            case close
        }
    }
    
    public init() {}

    public var body: some ReducerOf<Self> {
        Scope(state: \.content, action: \.content) {
            PopupDetailFeature()
        }

        Reduce { _, action in
            switch action {
            case let .content(.delegate(.favoriteChanged(popupUuid, isFavorited, favoriteCount))):
                return .send(.delegate(.favoriteChanged(
                    popupUuid: popupUuid,
                    isFavorited: isFavorited,
                    favoriteCount: favoriteCount
                )))
            case .content(.delegate(.popupSelected(let popupUuid))):
                return .send(.delegate(.pushPopupDetail(popupUuid: popupUuid)))
            case let .content(.delegate(.moreTapped(kind, popups))):
                return .send(.delegate(.showPopupCollection(kind: kind, popups: popups)))
            case .content(.delegate(.reviewsTapped(let reviews))):
                return .send(.delegate(.showReviews(reviews)))
            case .content(.delegate(.deactivated)):
                return .send(.delegate(.close))
            case .content:
                return .none
            case .delegate:
                return .none
            }
        }
    }
}

@Reducer
public struct SearchDestinationFeature {
    @Reducer
    public enum Path {
        case popupDetail(PopupDetailDestinationFeature)
        case popupCollection(PopupCollectionFeature)
        case reviewDetail(ReviewFeature)
    }

    @ObservableState
    public struct State: Equatable, Identifiable {
        public var id: UUID { search.id }
        var search: SearchFeature.State
        var path = StackState<Path.State>()
        /// 검색 결과에서 여는 팝업 상세가 아직 V1 API에 넘길 사용자 UUID
        let userUuid: String

        public init(
            userUuid: String,
            nickname: String
        ) {
            self.search = .init(nickname: nickname)
            self.userUuid = userUuid
        }

        public static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.search == rhs.search
            && lhs.userUuid == rhs.userUuid
            && pathsEqual(lhs.path, rhs.path)
        }

        private static func pathsEqual(
            _ lhs: StackState<Path.State>,
            _ rhs: StackState<Path.State>
        ) -> Bool {
            lhs.ids == rhs.ids
            && zip(lhs, rhs).allSatisfy(pathStatesEqual)
        }

        private static func pathStatesEqual(
            _ lhs: Path.State,
            _ rhs: Path.State
        ) -> Bool {
            switch (lhs, rhs) {
            case (.popupDetail(let lhsState), .popupDetail(let rhsState)):
                lhsState == rhsState
            case (.popupCollection(let lhsState), .popupCollection(let rhsState)):
                lhsState == rhsState
            case (.reviewDetail(let lhsState), .reviewDetail(let rhsState)):
                lhsState == rhsState
            default:
                false
            }
        }
    }

    public enum Action {
        case search(SearchFeature.Action)
        case path(StackActionOf<Path>)
        case delegate(Delegate)

        public enum Delegate: Equatable {
            case dismiss
        }
    }

    public init() {}

    public var body: some ReducerOf<Self> {
        Scope(state: \.search, action: \.search) {
            SearchFeature()
        }

        Reduce { state, action in
            switch action {
            case .search(.delegate(.dismiss)):
                return .send(.delegate(.dismiss))

            case .search(.delegate(.popupSelected(let popup))):
                appendPopupDetail(popupUuid: popup.popupUuid, state: &state)
                return .none

            case .path(.element(let id, let action)):
                return reducePathAction(id: id, action: action, state: &state)

            case .search,
                    .path,
                    .delegate:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
    }
}

private extension SearchDestinationFeature {
    /// 상세 화면은 `popupUuid`만 받아 직접 불러온다 (PopupDetail 스펙 D-6).
    func appendPopupDetail(popupUuid: String, state: inout State) {
        state.path.append(
            .popupDetail(
                .init(
                    popupUuid: popupUuid,
                    isAdmin: false,
                    hidesSystemTabBar: true
                )
            )
        )
    }

    func reducePathAction(
        id: StackElementID,
        action: Path.Action,
        state: inout State
    ) -> Effect<Action> {
        switch action {
        case .popupDetail(.delegate(.pushPopupDetail(let popupUuid))):
            appendPopupDetail(popupUuid: popupUuid, state: &state)
            return .none

        case let .popupDetail(.delegate(.showPopupCollection(kind, popups))):
            state.path.append(.popupCollection(.init(kind: kind, popups: popups)))
            return .none

        case .popupCollection(.delegate(.popupSelected(let popupUuid))):
            appendPopupDetail(popupUuid: popupUuid, state: &state)
            return .none

        case .popupDetail(.delegate(.showReviews(let reviews))):
            state.path.append(.reviewDetail(.init(reviews: reviews)))
            return .none

        case .popupDetail(.delegate(.close)):
            state.path.pop(from: id)
            return .none

        default:
            return .none
        }
    }
}

@Reducer
public struct NotificationDestinationFeature {
    @ObservableState
    public struct State: Equatable {
        public init() {}
    }
    
    public enum Action: Equatable {}
    
    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { _, _ in .none }
    }
}

@Reducer
public struct ServiceTermsDestinationFeature {
    @ObservableState
    public struct State: Equatable {
        public init() {}
    }
    
    public enum Action: Equatable {}
    
    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { _, _ in .none }
    }
}
