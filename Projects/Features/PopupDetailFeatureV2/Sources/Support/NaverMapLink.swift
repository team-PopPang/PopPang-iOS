import Foundation

/// 길찾기 버튼이 여는 네이버지도 주소
///
/// 좌표가 유효하면 대중교통 길찾기, 아니면 주소 검색이다. 둘 다 만들 수 없으면 버튼을 그리지 않는다.
/// 규칙은 Android `naverMapUri`(`PopupDetailLinks.kt`)와 네이버 지도 URL Scheme 문서를 따른다.
/// 네이버지도 설치 확인(`canOpenURL`)은 앱 Info.plist의 `LSApplicationQueriesSchemes`에 `nmap`이 있어야 동작한다.
enum NaverMapLink: Equatable {
    /// `nmap://route/public` 대중교통 길찾기. 출발지를 빼서 현재 위치에서 출발한다.
    case route(URL)
    /// `nmap://search` 주소 검색
    case search(URL)

    static let scheme = "nmap"
    /// 네이버지도가 없을 때 여는 App Store 페이지
    static let appStoreURL = URL(string: "https://apps.apple.com/app/id311867728")!

    var url: URL {
        switch self {
        case .route(let url), .search(let url):
            return url
        }
    }

    /// - Parameters:
    ///   - name: 목적지 이름(팝업 이름)
    ///   - address: 좌표가 무효할 때 검색할 주소(도로명, 없으면 지번)
    ///   - appName: 네이버지도에 알릴 앱 번들 ID
    static func make(latitude: Double?, longitude: Double?, name: String, address: String, appName: String) -> NaverMapLink? {
        if let latitude, let longitude, isValidDestination(latitude: latitude, longitude: longitude) {
            let url = makeURL(action: "route/public", query: [
                ("dlat", "\(latitude)"),
                ("dlng", "\(longitude)"),
                ("dname", name),
                ("appname", appName),
            ])
            return url.map(NaverMapLink.route)
        }
        let query = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.isEmpty == false else { return nil }
        return makeURL(action: "search", query: [("query", query), ("appname", appName)]).map(NaverMapLink.search)
    }

    /// 위도 -90 ~ 90, 경도 -180 ~ 180이고 (0, 0)이 아니면 유효하다. Android와 같은 범위다.
    static func isValidDestination(latitude: Double?, longitude: Double?) -> Bool {
        guard let latitude, let longitude else { return false }
        return (-90.0...90.0).contains(latitude)
            && (-180.0...180.0).contains(longitude)
            && (latitude != 0 || longitude != 0)
    }

    /// 값은 영문 · 숫자 · `-._~`만 그대로 두고 나머지는 모두 퍼센트 인코딩한다. 공백은 `%20`이다.
    private static func makeURL(action: String, query: [(String, String)]) -> URL? {
        let encoded = query.map { key, value in
            "\(key)=\(value.addingPercentEncoding(withAllowedCharacters: unreserved) ?? "")"
        }
        return URL(string: "\(scheme)://\(action)?\(encoded.joined(separator: "&"))")
    }

    private static let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
}
