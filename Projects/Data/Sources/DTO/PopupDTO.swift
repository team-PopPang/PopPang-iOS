import Core
import Domain
import Foundation

public struct PopupDTO: Decodable, Sendable {
    public let popupUuid: String
    public let name: String
    public let startDate: String
    public let endDate: String
    public let openTime: String?
    public let closeTime: String?
    public let address: String
    /// 명세상 null일 수 있다. 없거나 비어 있으면 일반 주소(`address`)를 대신 쓴다.
    public let roadAddress: String?
    public let region: String
    public let latitude: Double?
    public let longitude: Double?
    public let instaPostId: String?
    public let instaPostUrl: String?
    public let captionSummary: String
    public let imageUrlList: [String]
    /// 명세상 null일 수 있다. 없으면 이미지로 본다.
    public let mediaType: String?
    public let favoriteCount: Int
    public let viewCount: Int
    public let isFavorited: Bool
    /// 명세상 목록 API는 추천이 없으면 null을 준다. 없으면 빈 배열로 바꾼다.
    public let recommendList: [String]?
}

public extension PopupDTO {
    func toEntity() -> Popup {
        Popup(
            popupUuid: popupUuid,
            name: name,
            startDate: DateFormatter.popupDateFormat.date(from: startDate) ?? Date(),
            endDate: DateFormatter.popupDateFormat.date(from: endDate) ?? Date(),
            openTime: openTime,
            closeTime: closeTime,
            address: address,
            roadAddress: PopupFieldMapping.roadAddress(roadAddress, fallback: address),
            region: region,
            latitude: latitude,
            longitude: longitude,
            instaPostId: instaPostId,
            instaPostUrl: instaPostUrl,
            captionSummary: captionSummary,
            imageUrlList: PopupFieldMapping.imageUrlList(imageUrlList),
            mediaType: PopupFieldMapping.mediaType(mediaType),
            favoriteCount: favoriteCount,
            viewCount: viewCount,
            isFavorited: isFavorited,
            recommendList: recommendList ?? []
        )
    }
}

/// 목록(`PopupDTO`)과 상세(`PopupDetailDTO`)가 같은 기준으로 값을 바꾸도록 모은다.
enum PopupFieldMapping {
    /// 상대 경로 이미지는 이미지 서버 주소를 붙인다.
    static func imageUrlList(_ urls: [String]) -> [String] {
        urls.map { url in
            url.hasPrefix("http") ? url : Constants.PopPangAPI.imageURL + url
        }
    }

    /// 도로명 주소가 없거나 비어 있으면 일반 주소를 쓴다.
    static func roadAddress(_ roadAddress: String?, fallback address: String) -> String {
        roadAddress.flatMap { $0.isEmpty ? nil : $0 } ?? address
    }

    /// 미디어 종류가 없거나 모르는 값이면 이미지로 본다.
    static func mediaType(_ mediaType: String?) -> Popup.MediaType {
        mediaType.flatMap { Popup.MediaType(rawValue: $0.uppercased()) } ?? .image
    }

    /// 게시물 링크 하나를 인스타그램 · X · 홈페이지 중 하나로 판별한다. 쓸 수 없으면 `nil`이다.
    ///
    /// 서버는 X에서 모은 게시물 앞에 `x_`를 붙인다(`x_<주소>` 또는 `x_<게시물 번호>`).
    /// 순서는 Android `PopupSourceLink.kt`와 같다. 사용자 정보가 든 주소는 버리고, X 호스트 → `x_`+번호 →
    /// 주소가 아님 → `x_`인데 X가 아님 → 인스타그램 호스트 → 그 밖의 http · https 순으로 본다.
    static func sourceLink(instaPostUrl: String?, instaPostId: String?) -> PopupSourceLink? {
        let raw = (instaPostUrl ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let value = raw.hasPrefix(xPrefix) ? String(raw.dropFirst(xPrefix.count)) : raw
        let url = httpURL(value)
        let markedId = [raw, instaPostId ?? ""].lazy.compactMap(xStatusId).first
        let host = url?.host(percentEncoded: false)?.lowercased() ?? ""
        func matches(_ domain: String) -> Bool {
            host == domain || host.hasSuffix(".\(domain)")
        }

        if let url, url.user(percentEncoded: true)?.isEmpty == false || url.password(percentEncoded: true)?.isEmpty == false {
            return nil
        }
        if let url, matches("x.com") || matches("twitter.com") {
            return .x(url)
        }
        if let markedId, let statusURL = URL(string: "https://x.com/i/web/status/\(markedId)") {
            return .x(statusURL)
        }
        guard let url, raw.hasPrefix(xPrefix) == false else {
            return nil
        }
        return matches("instagram.com") ? .instagram(url) : .website(url)
    }

    /// 추천 대상 문구의 앞뒤 공백을 뺀다. 비면 `nil`이다. 문구 안의 줄바꿈은 그대로 둔다.
    static func recommendedAudience(_ text: String?) -> String? {
        guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), trimmed.isEmpty == false else {
            return nil
        }
        return trimmed
    }

    private static let xPrefix = "x_"

    /// `x_` 뒤가 숫자뿐이면 그 숫자(X 게시물 번호)를 돌려준다.
    private static func xStatusId(_ marker: String) -> String? {
        guard marker.hasPrefix(xPrefix) else { return nil }
        let id = marker.dropFirst(xPrefix.count)
        guard id.isEmpty == false, id.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return String(id)
    }

    /// 호스트가 있는 http · https 주소만 받는다.
    private static func httpURL(_ value: String) -> URL? {
        guard let url = URL(string: value),
              let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host(percentEncoded: true), host.isEmpty == false
        else { return nil }
        return url
    }
}
