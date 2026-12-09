import Foundation
import Testing
@testable import PopupDetailFeatureV2

/// 길찾기 버튼이 여는 네이버지도 주소. 기준은 Android `naverMapUri`(`PopupDetailLinks.kt`, main 7cef3a8)와
/// 네이버 지도 URL Scheme 문서다.
struct NaverMapLinkTests {
    private let appName = "kr.co.poppang.PopPang"

    @Test("좌표가 유효하면 대중교통 길찾기 주소를 만들고 목적지 이름을 인코딩해요")
    func route() {
        let link = NaverMapLink.make(latitude: 37.544, longitude: 127.055, name: "성수 팝업", address: "서울 성동구", appName: appName)

        #expect(link == .route(URL(string:
            "nmap://route/public?dlat=37.544&dlng=127.055&dname=%EC%84%B1%EC%88%98%20%ED%8C%9D%EC%97%85&appname=kr.co.poppang.PopPang"
        )!))
    }

    @Test("좌표가 없거나 (0,0)이거나 범위 밖이면 주소 검색 주소를 만들어요", arguments: [
        (Double?.none, Double?.none),
        (37.544, nil),
        (0.0, 0.0),
        (91.0, 127.0),
        (37.0, -181.0),
    ])
    func searchWhenInvalidCoordinate(coordinate: (Double?, Double?)) {
        let link = NaverMapLink.make(latitude: coordinate.0, longitude: coordinate.1, name: "성수 팝업", address: "서울 성동구", appName: appName)

        #expect(link == .search(URL(string:
            "nmap://search?query=%EC%84%9C%EC%9A%B8%20%EC%84%B1%EB%8F%99%EA%B5%AC&appname=kr.co.poppang.PopPang"
        )!))
    }

    @Test("좌표도 주소도 없으면 버튼을 그리지 않아요")
    func noDestination() {
        #expect(NaverMapLink.make(latitude: nil, longitude: nil, name: "성수 팝업", address: "  ", appName: appName) == nil)
    }

    @Test("이름 · 주소의 &, =, +, # 같은 글자도 인코딩해서 다른 값으로 읽히지 않게 해요")
    func reservedCharacters() {
        let link = NaverMapLink.make(latitude: 37.5, longitude: 127.0, name: "A&B=C+D#E", address: "", appName: appName)

        #expect(link?.url.absoluteString == "nmap://route/public?dlat=37.5&dlng=127.0&dname=A%26B%3DC%2BD%23E&appname=kr.co.poppang.PopPang")
    }

    @Test("좌표 유효 범위는 Android와 같아요")
    func validDestination() {
        #expect(NaverMapLink.isValidDestination(latitude: 90, longitude: 180))
        #expect(NaverMapLink.isValidDestination(latitude: -90, longitude: -180))
        #expect(NaverMapLink.isValidDestination(latitude: 0, longitude: 127))
        #expect(NaverMapLink.isValidDestination(latitude: 0, longitude: 0) == false)
        #expect(NaverMapLink.isValidDestination(latitude: .nan, longitude: 127) == false)
    }

    @Test("네이버지도가 없을 때 여는 App Store 주소예요")
    func appStore() {
        #expect(NaverMapLink.appStoreURL.absoluteString == "https://apps.apple.com/app/id311867728")
        #expect(NaverMapLink.scheme == "nmap")
    }
}
