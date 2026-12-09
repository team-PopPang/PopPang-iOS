import DSKit
import SwiftUI
import UIKit

/// 상세 화면의 공통 배치 값. Figma "팝업 상세 v2 (개선안)"(2432:8829)을 따른다.
/// DSKit 토큰에 없는 시안 값(칩 여백 · 모서리)은 이 화면에서만 쓰므로 여기에 둔다 (D-22).
enum PopupDetailLayout {
    /// 화면 좌우 여백. 상세 화면은 다른 화면(`PPSpacing.screenHorizontal`)보다 넓게 둔다.
    static let horizontalPadding = PPSpacing.s20
    /// 이름 위 카테고리 칩 모서리
    static let categoryChipCornerRadius: CGFloat = 8
    /// 카드 카테고리 칩 위아래 여백
    static let cardChipVerticalPadding: CGFloat = 3
    /// 카드 카테고리 칩 좌우 여백
    static let cardChipHorizontalPadding: CGFloat = 7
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

/// 상세 화면 글자색. Figma 시안 값이고, DSKit 토큰에 없는 색은 이 화면에서만 쓰므로 여기에 둔다 (D-22).
/// 시안의 #333과 흰색은 `PPColor.textPrimary` · `PPColor.background`와 같아 토큰을 쓴다.
enum PopupDetailColor {
    /// 팝업 이름 · 섹션 제목
    static let heading = Color(hex: "#111111")
    /// 장소 · 날짜 · 시간
    static let info = Color(hex: "#1A1A1A")
    /// 카드 팝업 이름
    static let cardName = Color(hex: "#222222")
    /// 추천 항목
    static let recommendItem = Color(hex: "#555555")
    /// 도로명 주소
    static let infoSecondary = Color(hex: "#7A7A7A")
    /// 더보기(› 아이콘 포함) · 카드 기간
    static let muted = Color(hex: "#888888")
    /// "이런 분께 추천해요"
    static let recommendTitle = Color(hex: "#8A8A8A")
    /// 카드 카테고리 칩 글자
    static let cardChip = Color(hex: "#6B7280")
    /// 카드 카테고리 칩 바탕
    static let cardChipBackground = Color(hex: "#F2F3F5")
    /// "운영 중" 글자. 바탕은 시안과 같은 `PPColor.successSubtle`(#E3F4EA)이다.
    static let openBadge = Color(hex: "#1E8A4C")
    /// 이름 위 카테고리 칩 글자
    static let categoryChip = Color(hex: "#D9530B")
    /// 이름 위 카테고리 칩 바탕
    static let categoryChipBackground = Color(hex: "#FDEFE6")
}

/// 상세 화면 글자 역할. 글꼴 · 굵기 · 크기 · 자간 · 행간 · 색이 모두 Figma 시안(2432:8829) 값이다 (D-20, D-21, D-22).
/// 글꼴은 시안대로 Noto Sans KR이다. 앱의 다른 화면은 S-Core Dream을 쓴다.
/// 행간은 시안 글상자의 한 줄 높이다. 시안에서 행간이 "auto"인 글자도 글상자 높이(글자 크기의 약 1.2배)를 적었다.
enum PopupDetailText: CaseIterable {
    /// 팝업 이름
    case title
    /// 이름 위 카테고리 칩
    case categoryChip
    /// 대표 사진 위 조회수 · 사진 번호
    case badge
    /// 장소 · 날짜 · 운영 시간
    case infoPrimary
    /// 도로명 주소
    case infoSecondary
    /// "운영 중" 배지
    case openBadge
    /// 길찾기 버튼
    case directions
    /// 팝업 소개 · SNS · 홈페이지 · 이런 팝업은 어때요?
    case sectionTitle
    /// 이 근처 다른 팝업. 시안에서 이 제목만 21pt다.
    case sectionTitleLarge
    /// 소개 본문
    case body
    /// "이런 분께 추천해요"
    case recommendTitle
    /// 추천 대상 항목
    case recommendItem
    /// 더보기
    case more
    /// 카드 카테고리 칩
    case cardChip
    /// 카드 팝업 이름
    case cardName
    /// 카드 운영 기간
    case cardPeriod
    /// 공유 버튼
    case share
    /// 찜 개수
    case favoriteCount

    var weight: UIFont.NotoSansKR {
        switch self {
        case .title, .categoryChip, .openBadge, .directions, .sectionTitle, .sectionTitleLarge, .recommendTitle, .share: .bold
        case .badge, .infoPrimary, .more, .cardChip, .cardName, .favoriteCount: .medium
        case .infoSecondary, .body, .recommendItem, .cardPeriod: .regular
        }
    }

    /// 글자 크기(pt)
    var size: CGFloat {
        switch self {
        case .title: 26
        case .sectionTitleLarge: 21
        case .sectionTitle: 20
        case .share: 18
        case .cardName: 17
        case .infoPrimary: 16
        case .directions, .body: 15
        case .infoSecondary, .recommendItem, .more, .cardPeriod, .favoriteCount: 14
        case .categoryChip, .badge, .recommendTitle: 13
        case .cardChip: 12
        case .openBadge: 11
        }
    }

    /// 한 줄 높이(pt). 시안의 고정 행간이거나 "auto" 글상자의 높이다.
    /// 카드 칩(12pt)은 컴포넌트 안쪽이라 재지 못해 다른 "auto" 글자처럼 크기의 1.2배로 정했다.
    var lineHeight: CGFloat {
        switch self {
        case .title: 36
        case .body: 26
        case .sectionTitleLarge: 25
        case .sectionTitle, .cardName: 24
        case .infoPrimary: 23
        case .recommendItem, .share: 22
        case .infoSecondary, .cardPeriod: 20
        case .directions: 18
        case .more, .favoriteCount: 17
        case .categoryChip, .badge, .recommendTitle: 16
        case .cardChip: 14
        case .openBadge: 13
        }
    }

    /// 자간(pt). 시안은 글자 크기의 -1%, 팝업 이름만 -2%다.
    var tracking: CGFloat {
        size * (self == .title ? -0.02 : -0.01)
    }

    var color: Color {
        switch self {
        case .title, .sectionTitle, .sectionTitleLarge: PopupDetailColor.heading
        case .categoryChip: PopupDetailColor.categoryChip
        case .badge, .share: PPColor.background
        case .infoPrimary: PopupDetailColor.info
        case .infoSecondary: PopupDetailColor.infoSecondary
        case .openBadge: PopupDetailColor.openBadge
        case .directions, .body, .favoriteCount: PPColor.textPrimary
        case .recommendTitle: PopupDetailColor.recommendTitle
        case .recommendItem: PopupDetailColor.recommendItem
        case .more, .cardPeriod: PopupDetailColor.muted
        case .cardChip: PopupDetailColor.cardChip
        case .cardName: PopupDetailColor.cardName
        }
    }

    var font: UIFont {
        .notoSansKR(weight, size: size)
    }

    /// 글상자를 `lineHeight`로 맞출 때 기본 줄 높이에 더할 값. Noto Sans KR의 기본 줄 높이(크기의 1.448배)가
    /// 시안 행간보다 큰 역할이 많아 음수가 흔하다.
    var lineGap: CGFloat {
        lineHeight - font.lineHeight
    }
}

extension View {
    /// 상세 화면 글자 역할의 글꼴 · 자간 · 행간 · 색을 적용한다.
    /// 줄 사이와 위아래 여백을 `lineGap`만큼 더하거나(음수면 빼서) 한 줄 높이를 시안 행간에 맞춘다.
    func popupDetailText(_ text: PopupDetailText) -> some View {
        let gap = text.lineGap
        return font(Font(text.font))
            .tracking(text.tracking)
            .lineSpacing(gap)
            .padding(.vertical, gap / 2)
            .foregroundStyle(text.color)
    }
}
