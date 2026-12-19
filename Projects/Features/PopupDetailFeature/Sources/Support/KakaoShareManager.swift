import Core
import Foundation
import KakaoSDKCommon
import KakaoSDKShare
import KakaoSDKTemplate
import SafariServices
import UIKit

final class KakaoShareManager {
    static let shared = KakaoShareManager()

    private let baseUniversalLink = "https://poppang.co.kr/popup/"
    private let appStoreURL = "https://apps.apple.com/kr/app/팝팡/id6753014613"

    private init() {}

    func shareAppOnly(
        title: String,
        description: String,
        imageUrl: String,
        popupId: String
    ) {
        guard let imageURL = URL(string: imageUrl) else { return }

        let universalLink = "\(baseUniversalLink)\(popupId)"
        let link = Link(
            webUrl: URL(string: appStoreURL),
            mobileWebUrl: URL(string: appStoreURL),
            androidExecutionParams: PopupDeepLink.androidExecutionParams(popupUuid: popupId),
            iosExecutionParams: PopupDeepLink.iosExecutionParams(popupUuid: popupId)
        )
        let button = Button(title: String(localized: "앱으로 보기", bundle: .module), link: link)
        let content = Content(
            title: title,
            imageUrl: imageURL,
            description: description,
            link: Link(
                webUrl: URL(string: universalLink),
                mobileWebUrl: URL(string: universalLink),
                androidExecutionParams: PopupDeepLink.androidExecutionParams(popupUuid: popupId),
                iosExecutionParams: PopupDeepLink.iosExecutionParams(popupUuid: popupId)
            )
        )

        shareWithTemplate(FeedTemplate(content: content, buttons: [button]))
    }

    private func shareWithTemplate(_ feedTemplate: FeedTemplate) {
        if ShareApi.isKakaoTalkSharingAvailable() {
            ShareApi.shared.shareDefault(templatable: feedTemplate) { result, error in
                if let error {
                    print("공유 실패:", error)
                } else if let result {
                    UIApplication.shared.open(result.url, options: [:])
                }
            }
        } else if let url = ShareApi.shared.makeDefaultUrl(templatable: feedTemplate) {
            let safariVC = SFSafariViewController(url: url)
            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let rootVC = scene.windows.first?.rootViewController {
                rootVC.present(safariVC, animated: true)
            }
        }
    }
}
