import ComposableArchitecture
import SwiftUI

@main
struct PopPangApp: App {
    @UIApplicationDelegateAdaptor(PopPangAppDelegate.self) private var appDelegate

    private let deepLinkHandler: AppDeepLinkHandler
    @State private var store: StoreOf<AppFeature>

    init() {
        // 라이브러리 초기화
        AppSDKInitializer.configure()
        
        // 의존성 그래프 생성
        let bootstrap = AppBootstrap.live()

        // Keep one root store for the app lifetime so session and navigation state survive body updates.
        self._store = State(initialValue: bootstrap.makeAppStore())
        
        // 앱으로 전달된 URL을 분석하여 소셜 로그인 콜백과 딥링크를 처리
        self.deepLinkHandler = AppDeepLinkHandler()
    }

    var body: some Scene {
        WindowGroup {
            AppRootFlowView(store: store)
                .versionUpdateAlert()
                .onOpenURL { url in
                    handleIncomingURL(url)
                }
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                    guard let url = activity.webpageURL else { return }
                    handleIncomingURL(url)
                }
        }
    }

    /// 로그인 콜백은 handler가 끝내고, 팝업 링크면 상세 화면을 열도록 root store에 알린다
    private func handleIncomingURL(_ url: URL) {
        guard let popupUuid = deepLinkHandler.handleIncomingURL(url) else { return }
        store.send(.popupLinkOpened(popupUuid: popupUuid))
    }
}
