import DSKit
import SwiftUI

/// 상세 화면의 공통 배치 값. Figma "팝업 상세 v2 (개선안)"(2432:8829)을 따른다.
enum PopupDetailLayout {
    /// 화면 좌우 여백. 상세 화면은 다른 화면(`PPSpacing.screenHorizontal`)보다 넓게 둔다.
    static let horizontalPadding = PPSpacing.s20
}

/// Figma 상세 시안(2432:8829)의 선 아이콘. 모듈의 `Assets.xcassets/Icon`에 템플릿 이미지로 있어
/// `foregroundStyle`로 색을 입힌다. 지구본 아이콘은 쓰지 않아 넣지 않았다.
enum PopupDetailIcon: String {
    case back = "detail_back"
    case calendar = "detail_calendar"
    case chevronRight = "detail_chevron_right"
    case clock = "detail_clock"
    case copy = "detail_copy"
    case eye = "detail_eye"
    case instagram = "detail_instagram"
    case navigation = "detail_navigation"
    case pin = "detail_pin"

    /// 한 변이 `size`인 정사각형에 맞춘 아이콘
    func image(size: CGFloat) -> some View {
        Image(rawValue, bundle: .module)
            .renderingMode(.template)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
    }
}

/// 상세 화면 글자 역할. 글꼴은 S-Core Dream(`PPTextStyle`)을 그대로 쓰고, 행간과 자간만 Figma 시안(2432:8829)에 맞춘다.
/// Figma는 자간이 글자 크기의 -1%(큰 제목 -2%)라서 DSKit 기본값(+2%)을 쓰면 글자 사이가 시안보다 넓어진다.
/// 행간이 `nil`인 역할은 Figma에서 "auto"(글자 크기의 약 1.2배)이므로 글꼴 고유 행간을 그대로 쓴다.
enum PopupDetailText {
    /// 팝업 이름(26pt, 행간 36)
    case title
    /// 구역 제목(20pt)
    case sectionTitle
    /// 주소·기간·운영 시간(15pt, 행간 23)
    case infoPrimary
    /// 도로명 주소처럼 보조 정보(14pt, 행간 20)
    case infoSecondary
    /// 소개 본문(15pt, 행간 26)
    case body
    /// 추천 대상 제목(13pt)
    case recommendTitle
    /// 추천 대상 항목(14pt, 행간 22)
    case recommendItem
    /// 카드 팝업 이름(17pt, 행간 24)
    case cardName
    /// 카드 운영 기간(14pt, 행간 20)
    case cardPeriod
    /// 카드 카테고리 칩(12pt)
    case cardChip
    /// 대표 사진 위 조회수·사진 번호(13pt)
    case badge
    /// 운영 중 배지(11pt)
    case openBadge
    /// 더보기(14pt)
    case more
    /// 길찾기 버튼(15pt)
    case directions
    /// 공유 버튼(18pt)
    case share
    /// 찜 개수(14pt)
    case favoriteCount

    private var style: PPTextStyle {
        switch self {
        case .title: .display
        case .sectionTitle: .title1
        case .infoPrimary, .body, .directions: .body1
        case .infoSecondary, .recommendItem, .cardPeriod, .more, .favoriteCount: .body2
        case .recommendTitle, .badge: .body3
        case .cardName: .title3
        case .cardChip: .body4
        case .openBadge: .caption1
        case .share: .title2
        }
    }

    private var weight: UIFont.SCDream {
        switch self {
        case .title, .sectionTitle, .recommendTitle, .openBadge, .directions, .share: .bold
        case .infoPrimary, .cardName, .cardChip, .badge, .more, .favoriteCount: .medium
        case .infoSecondary, .body, .recommendItem, .cardPeriod: .regular
        }
    }

    /// Figma에 적힌 행간(pt). `nil`이면 글꼴 고유 행간을 쓴다.
    private var lineHeight: CGFloat? {
        switch self {
        case .title: 36
        case .infoPrimary: 23
        case .infoSecondary, .cardPeriod: 20
        case .body: 26
        case .recommendItem: 22
        case .cardName: 24
        case .sectionTitle, .recommendTitle, .cardChip, .badge, .openBadge, .more, .directions, .share, .favoriteCount: nil
        }
    }

    /// 글자 크기 대비 자간 비율
    private var letterSpacing: CGFloat {
        self == .title ? -0.02 : -0.01
    }

    fileprivate var font: UIFont { style.uiFont(weight: weight) }

    /// 0이면 `ppStyleFont(_:lineHeightPt:)`가 행간을 더하지 않는다.
    fileprivate var lineHeightPt: CGFloat { lineHeight ?? 0 }

    fileprivate var letterSpacingPt: CGFloat { style.size * letterSpacing }
}

extension View {
    /// 상세 화면 글자 역할의 글꼴·행간·자간을 적용한다.
    func popupDetailText(_ text: PopupDetailText) -> some View {
        ppStyleFont(text.font, lineHeightPt: text.lineHeightPt, letterSpacingPt: text.letterSpacingPt)
    }
}
