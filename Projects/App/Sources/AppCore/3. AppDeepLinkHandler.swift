import Core
import Foundation
import GoogleSignIn
import KakaoSDKAuth

/// 앱으로 전달된 URL을 분석하여 소셜 로그인 콜백을 처리하고 팝업 링크를 구분합니다.
///
/// Google 로그인, Kakao 로그인, 팝업 링크를 순서대로 확인합니다.
/// 화면 전환은 하지 않고, 열어야 할 팝업 UUID만 호출한 쪽에 돌려줍니다.
@MainActor
struct AppDeepLinkHandler {
    /// 앱으로 전달된 URL을 처리합니다.
    ///
    /// - Parameter url: 앱에 전달된 로그인 콜백 또는 딥링크 URL
    /// - Returns: 상세 화면을 열어야 할 팝업 UUID. 로그인 콜백이거나 지원하지 않는 URL이면 `nil`
    func handleIncomingURL(_ url: URL) -> String? {
        // Google 로그인 인증 콜백 URL을 처리합니다.
        if GIDSignIn.sharedInstance.handle(url) {
            return nil
        }

        // Kakao 로그인 인증 콜백 URL인지 확인하고 처리합니다.
        if AuthApi.isKakaoTalkLoginUrl(url) {
            _ = AuthController.handleOpenUrl(url: url)
            return nil
        }

        return PopupDeepLink.popupUuid(from: url)
    }
}
