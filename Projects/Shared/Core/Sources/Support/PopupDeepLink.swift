import Foundation

/// 팝업 상세를 여는 링크의 규격
///
/// 카카오톡 공유 카드에 넣는 값과 링크를 받아 읽는 값을 한곳에서 정한다.
/// Android 앱과 같은 키(`popupUuid`)를 쓰므로 키를 바꿀 때는 Android와 함께 맞춘다.
public enum PopupDeepLink {
    private static let popupUuidKey = "popupUuid"
    /// iOS 앱이 예전에 쓰던 키. 이미 보낸 카드와 이전 버전 앱을 위해 남긴다.
    private static let legacyPopupIDKey = "popupId"

    // MARK: - 공유

    /// 카카오톡 공유 카드가 Android 앱을 열 때 넘기는 값
    public static func androidExecutionParams(popupUuid: String) -> [String: String] {
        [popupUuidKey: popupUuid]
    }

    /// 카카오톡 공유 카드가 iOS 앱을 열 때 넘기는 값
    public static func iosExecutionParams(popupUuid: String) -> [String: String] {
        [
            popupUuidKey: popupUuid,
            legacyPopupIDKey: popupUuid,
        ]
    }

    // MARK: - 수신

    /// 링크에서 팝업 UUID를 꺼낸다. 팝업 상세 링크가 아니면 `nil`이다.
    ///
    /// - `kakao{앱 키}://kakaolink?popupUuid={uuid}` (예전 키 `popupId`도 읽는다)
    /// - `https://poppang.co.kr/popup/{uuid}`
    /// - `https://poppang.co.kr/store/detail?popupUuid={uuid}`
    public static func popupUuid(from url: URL) -> String? {
        if url.scheme?.hasPrefix("kakao") == true, url.host == "kakaolink" {
            return queryValue(popupUuidKey, in: url) ?? queryValue(legacyPopupIDKey, in: url)
        }

        guard url.scheme == "https",
              url.host == ExternalLinkConfig.popupUniversalLinkBaseURL.host
        else {
            return nil
        }

        let path = url.pathComponents.filter { $0 != "/" }
        if path.count == 2, path[0] == "popup" {
            return validated(path[1])
        }
        if path == ["store", "detail"] {
            return queryValue(popupUuidKey, in: url)
        }
        return nil
    }

    private static func queryValue(_ name: String, in url: URL) -> String? {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?
            .first { $0.name == name }?
            .value
            .flatMap(validated)
    }

    /// 앱 밖에서 들어온 값이 API 경로에 그대로 쓰이므로 UUID에 쓰는 문자만 받는다.
    private static func validated(_ value: String) -> String? {
        let isValid = !value.isEmpty && value.allSatisfy {
            $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-")
        }
        return isValid ? value : nil
    }
}
