import ComposableArchitecture
import AuthFeatureV2
import Core
import Domain
import MaintenanceFeature
import OnboardingFeatureV2
import MainTabFeature

/// 앱 최상위에서 표시할 화면
enum AppRootDestination: Equatable, Sendable {
    case launch     /// 시작
    case maintenance /// 서버 헬스 체크 실패 안내
    case onboarding /// 온보딩
    case auth       /// 로그인
    case register   /// 회원정보 입력 화면
    case main       /// 로그인 완료 후 메인 화면
}

/// 앱 실행 시 저장된 세션을 확인한 결과를 나타낸다
enum AppLaunchResolution {
    /// 사용자 정보 없이 특정 화면으로 이동
    case destination(AppRootDestination)
    
    /// 인증과 회원가입이 모두 완료된 사용자
    case authenticated(User)
    
}

extension AppFeature.OnboardingPath.State: Equatable {}

@Reducer
struct AppFeature {
    @ObservableState
    struct State: Equatable {
        /// 여러 하위 Feature가 공유하는 사용자 세션
        @Shared var session: UserSession
        
        /// 현재 앱 루트에 표시할 화면
        var destination: AppRootDestination = .launch

        /// 점검 화면을 띄운 이유
        var maintenanceReason: MaintenanceReason = .serverUnavailable

        /// 점검 화면에서 서버 헬스 체크를 다시 확인하는 중인지 여부
        var isCheckingServerHealth = false

        /// 기본 로그인 화면의 상태
        var auth = AuthFeature.State()
        
        /// 추가 회원정보 입력이 필요할 때 생성되는 상태
        var registerFlow: RegisterFlowFeature.State?
        
        /// 온보딩 화면의 상태
        var onboarding = OnboardingFeature.State()
        
        /// /// 온보딩 내부 NavigationStack 경로
        var onboardingPath = StackState<OnboardingPath.State>()
        
        /// 메인 화면에 진입했을 때 생성되는 상태
        var mainTab: MainTabFeature.State?

        /// SwiftUI가 MainTab view tree를 해제하는 동안의 로그아웃 전환 여부
        var isLoggingOut = false

        /// 링크로 받았지만 메인 화면이 아직 없어 열지 못한 팝업 UUID. 로그인이 끝나면 연다
        var pendingPopupUuid: String?

        /// 초기 사용자 세션을 전달받아 공유 상태로 생성
        init(session: UserSession = .init()) {
            self._session = Shared(value: session)
        }
    }

    enum Action {
        /// 앱 실행 시 저장된 세션과 초기 화면을 확인
        case launchTask
        
        /// 점검 화면에서 다시 시도를 눌렀을 때 전달
        case maintenanceRetryTapped

        /// 앱 실행 상태 확인이 완료됐을 때 전달
        case launchResolved(UserSession, AppRootDestination)

        /// 서버 헬스 체크에 실패했을 때 전달
        case serverHealthCheckFailed(MaintenanceReason)

        /// Actions
        case auth(AuthFeature.Action)
        case registerFlow(RegisterFlowFeature.Action)
        case onboarding(OnboardingFeature.Action)
        case onboardingPath(StackActionOf<OnboardingPath>)
        
        /// 소셜 인증이 완료됐을 때 사용자 정보를 전달
        case authCompleted(User)
        
        /// 추가 회원정보 등록이 완료됐을 때 사용자 정보를 전달
        case registerCompleted(User)

        /// 소셜 로그인 결과 가입이 필요할 때 전달
        case signupRequired(Provider)

        /// 가입을 끝낼 수 없어 안내와 함께 로그인부터 다시 해야 할 때 전달
        case signupAborted(errorMessage: String)

        /// 앱을 쓰는 중에 인증 토큰을 쓸 수 없게 돼 다시 로그인해야 할 때 전달
        case sessionExpired

        /// 카카오톡 공유 카드나 웹 링크로 팝업 상세를 열어야 할 때 전달
        case popupLinkOpened(popupUuid: String)

        /// 메인 탭 루트 view가 화면에서 사라졌음을 전달
        case mainTabViewDidDisappear

        /// MainTab view tree 해제 이후 state를 제거
        case logoutTeardownCompleted

        /// 온보딩 NavigationStack이 화면에서 사라졌음을 전달
        case onboardingRootDidDisappear

        /// 온보딩 view tree 해제 이후 navigation state를 제거
        case onboardingTeardownCompleted
        
        /// 메인 탭 Feature의 액션
        case mainTab(MainTabFeature.Action)
    }

    private enum CancelID {
        case loginRequiredObservation
        /// 로그인한 사용자의 마이그레이션. 로그아웃하면 취소해 다음 계정의 토큰으로 요청이 나가지 않게 한다.
        case migration
    }

    /// 온보딩 화면에서 이동할 수 있는 경로
    @Reducer
    enum OnboardingPath {
        case auth(AuthFeature)
    }

    /// 사용자 세션을 불러오고 저장하거나 제거하는 TCA 의존성
    @Dependency(\.localSessionClient) private var localSessionClient: LocalSessionClient

    /// 앱 시작 시 서버 헬스 체크를 요청하는 TCA 의존성
    @Dependency(\.serverHealthClient) private var serverHealthClient: ServerHealthClient

    /// 메인 화면에 들어갈 때 이미 가입한 사용자의 서버 데이터를 보정하는 TCA 의존성
    @Dependency(\.appMigrationClient) private var appMigrationClient: AppMigrationClient

    /// 온보딩 완료 여부 등의 로컬 값을 동기적으로 관리
    private let sessionStorage: LocalSessionStorage
    
    /// 저장된 정보와 현재 세션을 바탕으로 초기 화면을 결정
    private let launchStateResolver: AppLaunchStateResolver

    init(
        sessionStorage: LocalSessionStorage,
        launchStateResolver: AppLaunchStateResolver
    ) {
        self.sessionStorage = sessionStorage
        self.launchStateResolver = launchStateResolver
    }

    var body: some ReducerOf<Self> {
        // 기본 로그인 화면을 AppFeature에 연결
        Scope(state: \.auth, action: \.auth) {
            AuthFeature()
        }

        // 추가 회원정보 입력 상태가 존재할 때만 RegisterFlowFeature를 실행
        EmptyReducer()
            .ifLet(\.registerFlow, action: \.registerFlow) {
                RegisterFlowFeature()
            }

        // 온보딩 화면을 AppFeature에 연결
        Scope(state: \.onboarding, action: \.onboarding) {
            OnboardingFeature()
        }

        // Child logout actions must be reduced before this parent removes mainTab state.
        EmptyReducer()
            .ifLet(\.mainTab, action: \.mainTab) {
                MainTabFeature()
            }

        Reduce { state, action in
            switch action {
            case .launchTask:
                // 초기 화면 확인이 중복 실행되지 않도록 launch 상태에서만 처리
                guard state.destination == .launch else { return .none }
                return .merge(
                    resolveLaunch(),
                    observeLoginRequired()
                )

            case .maintenanceRetryTapped:
                // 다시 확인하는 중에 누른 버튼은 무시
                guard state.destination == .maintenance,
                      !state.isCheckingServerHealth
                else {
                    return .none
                }
                state.isCheckingServerHealth = true
                return resolveLaunch()

            case .launchResolved(let session, let destination):
                // 확인한 세션과 목적지를 앱 루트 상태에 반영
                state.isCheckingServerHealth = false
                applyLaunchState(
                    session: session,
                    destination: destination,
                    state: &state
                )
                // 자동 로그인으로 메인 화면에 들어가면 남은 마이그레이션을 실행
                guard state.destination == .main, let user = session.user else { return .none }
                // 로그인 복구가 끝났으므로 푸시 토큰을 서버에 보낸다(로그인으로 들어온 경우는 configureAuthenticatedSession에서 보낸다)
                AppNotificationManager.shared.startSession()
                return .merge(
                    runPendingMigrations(userUuid: user.userUuid),
                    openPendingPopupIfPossible(state: &state)
                )

            case .serverHealthCheckFailed(let reason):
                // 로그인 흐름으로 가지 않고 점검 화면을 표시
                state.isCheckingServerHealth = false
                state.maintenanceReason = reason
                state.destination = .maintenance
                return .none

            case .onboarding(.delegate(.authRequested)):
                // 사용자가 온보딩에서 로그인을 선택했으므로 온보딩 완료 여부를 저장
                sessionStorage.setOnboardingCompleted(true)
                
                // 로그인 화면이 중복으로 push되지 않도록 경로가 비어 있을 때만 추가
                if state.onboardingPath.isEmpty {
                    state.onboardingPath.append(.auth(.init()))
                }
                return .none

            case let .auth(.delegate(.authenticated(user))),
                 let .onboardingPath(.element(_, .auth(.delegate(.authenticated(user))))):
                // 루트 로그인과 온보딩 내부 로그인의 성공 결과를 하나의 공통 액션으로 통합
                return .send(.authCompleted(user))

            case let .auth(.delegate(.signupRequired(provider))),
                 let .onboardingPath(.element(_, .auth(.delegate(.signupRequired(provider))))):
                // 루트 로그인과 온보딩 내부 로그인의 가입 필요 결과를 하나의 공통 액션으로 통합
                return .send(.signupRequired(provider))

            case let .registerFlow(.delegate(.completed(user))):
                // 추가 회원정보 등록 완료 결과를 공통 액션으로 전달
                return .send(.registerCompleted(user))

            case let .registerFlow(.delegate(.loginRequired(errorMessage))):
                return .send(.signupAborted(errorMessage: errorMessage))

            case .signupRequired(let provider):
                applySignupRequired(provider, state: &state)
                return .none

            case .signupAborted(let errorMessage):
                // 가입 화면을 닫고, 안내와 함께 로그인 화면을 다시 보여 준다
                state.registerFlow = nil
                state.auth = .init(errorMessage: errorMessage)
                state.destination = .auth
                return .none

            case .sessionExpired:
                // 메인 화면을 쓰는 중일 때만 로그아웃 전환을 시작한다. 로그인 화면에서 온 알림은 무시한다
                guard state.destination == .main, !state.isLoggingOut else { return .none }
                beginLoggedOutTransition(state: &state)
                return .merge(
                    .cancel(id: CancelID.migration),
                    .run { [localSessionClient] _ in
                        await localSessionClient.clear()
                    }
                )

            case .popupLinkOpened(let popupUuid):
                // 여러 번 열면 마지막 링크만 남긴다
                state.pendingPopupUuid = popupUuid
                return openPendingPopupIfPossible(state: &state)

            case .authCompleted(let user):
                // 인증 완료 사용자 정보를 앱 상태에 반영
                applyAuthenticatedUser(user, state: &state)

                // 최신 사용자 세션을 로컬에 저장하고, 메인 화면에 들어가며 남은 마이그레이션을 실행
                return .merge(
                    .run { _ in
                        await localSessionClient.saveUser(user)
                    },
                    runPendingMigrations(userUuid: user.userUuid),
                    openPendingPopupIfPossible(state: &state)
                )

            case .registerCompleted(let user):
                // 회원가입 완료 사용자 정보를 앱 상태에 반영. 가입 요청이 가입 OS를 보내므로 마이그레이션은 하지 않는다
                applyAuthenticatedUser(user, state: &state)

                // 최신 사용자 세션을 로컬에 저장
                return .merge(
                    .run { _ in
                        await localSessionClient.saveUser(user)
                    },
                    openPendingPopupIfPossible(state: &state)
                )

            case .mainTab(.delegate(.logout)):
                // Keep mainTab alive until SwiftUI completes its pending lifecycle callbacks.
                guard !state.isLoggingOut else { return .none }
                beginLoggedOutTransition(state: &state)
                return .merge(
                    .cancel(id: CancelID.migration),
                    .run { [localSessionClient] _ in
                        await localSessionClient.clear()
                    }
                )

            case .mainTabViewDidDisappear:
                // Child views can finish their lifecycle callbacks before optional state is removed.
                guard state.isLoggingOut else { return .none }
                return .run { send in
                    await Task.yield()
                    await send(.logoutTeardownCompleted)
                }

            case .logoutTeardownCompleted:
                guard state.isLoggingOut else { return .none }
                finishLoggedOutTransition(state: &state)
                return .none

            case .onboardingRootDidDisappear:
                // Keep the bound path alive until SwiftUI finishes its pending write-back.
                guard state.destination != .onboarding else { return .none }
                return .run { send in
                    await Task.yield()
                    await send(.onboardingTeardownCompleted)
                }

            case .onboardingTeardownCompleted:
                guard state.destination != .onboarding else { return .none }
                state.onboarding = .init()
                state.onboardingPath = StackState()
                return .none

            case .auth:
                return .none

            case .registerFlow:
                return .none

            case .onboardingPath:
                return .none

            case .onboarding:
                return .none

            case .mainTab:
                return .none
            }
        }
        // 온보딩 NavigationStack에 포함된 각 화면의 Reducer를 연결
        .forEach(\.onboardingPath, action: \.onboardingPath)
    }
}

private extension AppFeature {
    func beginLoggedOutTransition(state: inout State) {
        // 로그아웃·세션 만료: 기다리던 푸시 토큰 전송을 취소하고 다시 로그인할 때까지 보내지 않는다.
        AppNotificationManager.shared.endSession()
        state.isLoggingOut = true
        state.destination = .onboarding
        state.auth = .init()
        state.registerFlow = nil
        state.onboarding = .init()
        state.onboardingPath = StackState()
    }

    func finishLoggedOutTransition(state: inout State) {
        state.mainTab = nil
        state.$session.withLock { $0 = UserSession() }
        state.isLoggingOut = false
    }

    /// 서버 헬스 체크와 저장된 세션 확인을 함께 시작하고 앱 시작 화면을 결정
    func resolveLaunch() -> Effect<Action> {
        let sessionStorage = sessionStorage
        let launchStateResolver = launchStateResolver

        return .run { [localSessionClient, serverHealthClient] send in
            // 서버가 정상일 때 기다림이 늘지 않도록 헬스 체크와 자동 로그인을 동시에 시작
            async let serverHealth = serverHealthClient.check()
            async let loadedSession = localSessionClient.load()

            // 온보딩 완료 여부 등 동기 저장 정보 확인
            let latestSnapshot = sessionStorage.loadSnapshot()

            switch await serverHealth {
            case .healthy:
                break

            case .unhealthy:
                // 저장된 로그인 정보는 지우지 않고 점검 화면으로 이동
                await send(.serverHealthCheckFailed(.serverUnavailable))
                return

            case .offline:
                await send(.serverHealthCheckFailed(.offline))
                return
            }

            // 저장된 사용자 세션을 비동기로 불러옴
            let session = await loadedSession

            // 저장 정보와 세션을 조합해 앱 최초 화면을 결정
            let destination = launchStateResolver.resolve(
                snapshot: latestSnapshot,
                session: session
            )

            await send(.launchResolved(session, destination))
        }
    }
    
    /// 링크로 받은 팝업이 있고 메인 화면을 쓸 수 있으면 상세 화면을 연다. 아니면 그대로 두고 로그인이 끝날 때 다시 부른다.
    func openPendingPopupIfPossible(state: inout State) -> Effect<Action> {
        guard let popupUuid = state.pendingPopupUuid,
              state.destination == .main,
              state.mainTab != nil,
              !state.isLoggingOut
        else {
            return .none
        }
        state.pendingPopupUuid = nil
        return .send(.mainTab(.popupLinkOpened(popupUuid: popupUuid)))
    }

    /// 메인 화면에 들어갈 때 이 사용자에게 남은 마이그레이션을 실행한다. 화면 전환은 기다리지 않는다.
    ///
    /// 로그아웃하면 취소한다. 요청은 그때의 Access Token으로 나가므로, 다음 계정의 토큰으로 이전 사용자의 마이그레이션을 하지 않게 한다.
    func runPendingMigrations(userUuid: String) -> Effect<Action> {
        .run { [appMigrationClient] _ in
            await appMigrationClient.run(userUuid)
        }
        .cancellable(id: CancelID.migration, cancelInFlight: true)
    }

    /// 앱 실행 시 불러온 세션과 목적지를 최상위 상태에 반영
    func applyLaunchState(
        session: UserSession,
        destination: AppRootDestination,
        state: inout State
    ) {
        state.isLoggingOut = false

        // 공유 세션을 최신 값으로 교체
        state.$session.withLock { $0 = session }
        state.destination = destination
        
        // 이전 인증 및 화면 전환 상태를 초기화
        state.auth = .init()
        state.registerFlow = nil
        state.onboarding = .init()
        state.onboardingPath = StackState()

        if destination == .main, session.user != nil {
            // 인증과 회원정보 등록이 완료됐다면 메인 탭 상태를 생성
            state.mainTab = state.mainTab ?? .init(session: state.$session)
        } else {
            // 그 외 화면에서는 메인 탭 상태를 유지하지 않는다
            state.mainTab = nil
        }
    }

    /// 인증 또는 회원가입이 완료된 사용자를 앱 상태에 반영
    func applyAuthenticatedUser(_ user: User, state: inout State) {
        // A new authentication result must not reuse a MainTab state retained for logout teardown.
        state.isLoggingOut = false
        state.mainTab = nil
        let shouldDeferOnboardingTeardown = state.destination == .onboarding
        
        // 온보딩 완료 여부와 푸시 토큰 동기화를 처리
        configureAuthenticatedSession(user)
        
        // 모든 하위 Feature가 공유하는 세션에 사용자를 저장
        state.$session.withLock { $0.user = user }
        
        // 인증 관련 임시 상태를 초기화
        state.auth = .init()
        if !shouldDeferOnboardingTeardown {
            state.onboarding = .init()
            state.onboardingPath = StackState()
        }

        // V2 로그인·가입 결과의 사용자는 가입을 마친 사용자이므로 메인 화면으로 이동
        state.registerFlow = nil
        state.mainTab = state.mainTab ?? .init(session: state.$session)
        state.destination = .main
    }

    /// 소셜 로그인 결과 가입이 필요하면 회원정보 입력 화면으로 이동
    func applySignupRequired(_ provider: Provider, state: inout State) {
        state.isLoggingOut = false
        state.mainTab = nil
        let shouldDeferOnboardingTeardown = state.destination == .onboarding

        // 가입하는 사용자도 온보딩을 마친 것으로 저장
        sessionStorage.setOnboardingCompleted(true)

        state.auth = .init()
        if !shouldDeferOnboardingTeardown {
            state.onboarding = .init()
            state.onboardingPath = StackState()
        }
        state.registerFlow = .init(provider: provider)
        state.destination = .register
    }

    /// 앱을 쓰는 동안 "다시 로그인 필요" 알림을 받아 로그아웃 전환으로 보낸다
    func observeLoginRequired() -> Effect<Action> {
        .run { [localSessionClient] send in
            for await _ in localSessionClient.loginRequiredEvents() {
                await send(.sessionExpired)
            }
        }
        .cancellable(id: CancelID.loginRequiredObservation, cancelInFlight: true)
    }

    /// 인증 완료 후 필요한 앱 외부 상태를 설정
    func configureAuthenticatedSession(_ user: User) {
        // 인증까지 완료된 사용자는 온보딩을 완료한 것으로 저장
        sessionStorage.setOnboardingCompleted(true)
        
        // 로그인 전 저장됐던 푸시 토큰을 현재 사용자 계정과 동기화
        AppNotificationManager.shared.startSession()
    }
}
