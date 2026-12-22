import DSKit
import SwiftUI
import UIKit

/// 상세 화면의 공통 배치 값. Figma "팝업 상세 v2 (개선안)"(2432:8829)을 따른다.
/// DSKit 토큰에 없는 시안 여백 · 모서리는 이 화면에서만 쓰므로 여기에 둔다 (D-22, D-23).
/// 시안의 테두리는 크기에 들어가므로(복사 버튼 34, 길찾기 46) 테두리는 안쪽으로 그린다(`strokeBorder`).
enum PopupDetailLayout {
    /// 화면 좌우 여백. 상세 화면은 다른 화면(`PPSpacing.screenHorizontal`)보다 넓게 둔다.
    static let horizontalPadding = PPSpacing.s20
    /// SNS와 소개 사이 회색 띠 높이 (2432:8919)
    static let sectionBandHeight = PPSpacing.s8
    /// 방문 정보 아래 회색 띠 높이. 시안은 높이 8인 띠 두 개를 붙여 그린다 (2432:8898, 2432:8906).
    static let visitInfoBandHeight = PPSpacing.s8 * 2
    /// 테두리 두께. 시안은 테두리도 크기에 넣는다.
    static let borderWidth: CGFloat = 1

    // MARK: 대표 이미지 (2432:8830)

    /// 조회수 · 사진 번호 배지와 사진 가장자리 사이
    static let heroBadgeInset: CGFloat = 16
    /// 조회수 · 사진 번호 배지 위아래 여백
    static let heroBadgeVerticalPadding: CGFloat = 7
    /// 조회수 배지 오른쪽 여백 (왼쪽은 12)
    static let viewCountBadgeTrailingPadding: CGFloat = 14
    /// 조회수 배지의 눈 아이콘과 글자 사이
    static let viewCountBadgeSpacing: CGFloat = 6

    // MARK: 이름 (2432:8855)

    /// 이름 영역 위아래 여백
    static let titleVerticalPadding: CGFloat = 22
    /// 이름 위 카테고리 칩 모서리
    static let categoryChipCornerRadius: CGFloat = 8

    // MARK: 방문 정보 (2432:8860)

    /// 정보 줄 · 지도 · 길찾기 사이
    static let visitInfoSpacing: CGFloat = 14
    /// 방문 정보 아래 여백
    static let visitInfoBottomPadding: CGFloat = 28
    /// "운영 중" 배지 좌우 여백
    static let openBadgeHorizontalPadding: CGFloat = 6
    /// "운영 중" 배지 모서리
    static let openBadgeCornerRadius: CGFloat = 4
    /// 지도 미리보기 · 길찾기 버튼 모서리
    static let mapCornerRadius: CGFloat = 12
    /// 길찾기 아이콘과 글자 사이
    static let directionsSpacing: CGFloat = 6

    // MARK: 지도 마커 (2623:5528)

    /// 마커 동그라미 지름. 테두리를 포함한다.
    static let markerRingSize: CGFloat = 30
    static let markerRingBorderWidth: CGFloat = 2
    /// 동그라미 안 가게 아이콘 크기
    static let markerIconSize: CGFloat = 16
    /// 이름표 위아래 여백
    static let markerLabelVerticalPadding: CGFloat = 3
    static let markerLabelCornerRadius: CGFloat = 8
    /// 이름표 최대 너비. 시안에는 없는 값이다. 긴 이름이 지도를 다 덮지 않게 넘치면 "…"로 줄인다 (D-28).
    static let markerLabelMaxWidth: CGFloat = 160

    // MARK: 소개 (2432:8899)

    static let introTopPadding: CGFloat = 28
    static let introBottomPadding: CGFloat = 32
    /// 소개 제목 · 본문 · 추천 상자 사이
    static let introSpacing: CGFloat = 16
    static let recommendBoxVerticalPadding: CGFloat = 16
    static let recommendBoxHorizontalPadding: CGFloat = 18
    static let recommendBoxCornerRadius: CGFloat = 14

    // MARK: SNS (2432:8907)

    static let sourceTopPadding: CGFloat = 16
    static let sourceBottomPadding: CGFloat = 25
    /// 출처 버튼 모서리
    static let sourceButtonCornerRadius: CGFloat = 12

    // MARK: 카드 목록 (2432:8920)

    /// 카드 목록 섹션 위아래 여백. 두 섹션이 이어지면 사이가 이 값의 두 배다.
    static let cardListVerticalPadding: CGFloat = 28
    /// 카드 목록 제목 줄과 카드 사이
    static let cardListHeaderSpacing: CGFloat = 18
    /// 포스터 모서리
    static let posterCornerRadius: CGFloat = 8
    /// 카드 카테고리 칩 위아래 여백
    static let cardChipVerticalPadding: CGFloat = 3
    /// 카드 카테고리 칩 좌우 여백
    static let cardChipHorizontalPadding: CGFloat = 7

    // MARK: 하단 막대 (2432:8946)

    /// 막대 위 선(1)을 포함한 위 여백. 시안은 선 1 + 여백 14다.
    static let bottomBarTopPadding: CGFloat = 15
    /// 화면 아래 끝과 공유 버튼 사이. 시안처럼 안전 영역과 상관없이 화면 끝에서 잰다.
    static let bottomBarBottomPadding: CGFloat = 30
    /// 공유 버튼 모서리
    static let shareCornerRadius: CGFloat = 14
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
    case heart = "detail_heart"
    case instagram = "detail_instagram"
    case navigation = "detail_navigation"
    case pin = "detail_pin"
    case store = "detail_store"
}

/// 상세 시안 선 아이콘 하나를 한 변이 `size`인 정사각형에 맞춰 그린다. 색은 바깥에서 `foregroundStyle`로 입힌다.
struct PopupDetailIconImage: View {
    let icon: PopupDetailIcon
    let size: CGFloat

    var body: some View {
        Image(icon.rawValue, bundle: .module)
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

    /// 뒤로가기 아이콘 (2432:8832)
    static let backIcon = Color(hex: "#1A1A1A")
    /// 주소 복사 아이콘 (2432:8872)
    static let copyIcon = Color(hex: "#555555")

    /// 지도 마커 동그라미 테두리 (2623:5529)
    static let markerRing = Color(hex: "#F04438")
    /// 지도 마커 동그라미 안쪽 (2623:5530)
    static let markerThumb = Color(hex: "#F7D59B")
    /// 지도 마커 가게 아이콘 (2623:5531)
    static let markerIcon = Color(hex: "#8A6A48")
    /// 지도 마커 이름표 글자 (2623:5536)
    static let markerName = Color(hex: "#191919")

    /// 섹션 사이 회색 띠 (2432:8898). 카드 칩 바탕과 같은 색이다.
    static let sectionBand = Color(hex: "#F2F3F5")
    /// 조회수 · 사진 번호 배지 바탕 (2432:8848)
    static let heroBadgeBackground = Color(hex: "#3A3A3A").opacity(0.85)
    /// 복사 · 길찾기 버튼 테두리 (2432:8871, 2432:8894)
    static let buttonBorder = Color(hex: "#DDDDDD")
    /// 추천 상자 테두리 (2432:8902)
    static let recommendBoxBorder = Color(hex: "#E6E6E6")
    /// 출처 버튼 바탕 (2432:8910)
    static let sourceButtonBackground = Color(hex: "#F2F2F2")
}

/// 상세 화면 글자 역할. 글꼴 · 굵기 · 크기 · 자간 · 행간 · 색이 모두 Figma 시안(2432:8829) 값이다 (D-20, D-21, D-22, D-23).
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
    /// 지도 마커 이름표
    case markerName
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
        case .title, .categoryChip, .openBadge, .markerName, .directions, .sectionTitle, .sectionTitleLarge,
             .recommendTitle, .share: .bold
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
        case .openBadge, .markerName: 11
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
        case .openBadge, .markerName: 13
        }
    }

    /// 자간(pt). 시안은 글자 크기의 -1%, 팝업 이름과 지도 마커 이름표만 -2%다.
    var tracking: CGFloat {
        switch self {
        case .title, .markerName: size * -0.02
        default: size * -0.01
        }
    }

    var color: Color {
        switch self {
        case .title, .sectionTitle, .sectionTitleLarge: PopupDetailColor.heading
        case .categoryChip: PopupDetailColor.categoryChip
        case .badge, .share: PPColor.background
        case .infoPrimary: PopupDetailColor.info
        case .infoSecondary: PopupDetailColor.infoSecondary
        case .openBadge: PopupDetailColor.openBadge
        case .markerName: PopupDetailColor.markerName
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

    /// 시안에서 행간이 "auto"인 역할. 나머지는 시안에 고정 행간(px)이 적혀 있다.
    var usesAutoLineHeight: Bool {
        switch self {
        case .categoryChip, .badge, .openBadge, .markerName, .directions, .sectionTitle, .sectionTitleLarge,
             .recommendTitle, .more, .cardChip, .share, .favoriteCount: true
        case .title, .infoPrimary, .infoSecondary, .body, .recommendItem, .cardName, .cardPeriod: false
        }
    }

    /// 글자를 위아래로 옮길 값(pt, 음수면 위로). 글상자 크기는 그대로다.
    /// 시안은 행간이 "auto"인 글자를 글꼴의 OS/2 typo 지표(위 0.88, 아래 0.12)로 글상자 가운데에 놓는다.
    /// iOS는 hhea 지표(위 1.16, 아래 0.288)로 놓으므로, 그대로 두면 글자가 크기의 약 5.6%만큼 시안보다 아래에 그려진다.
    /// 고정 행간 글자는 시안과 같은 높이에 그려져서 옮기지 않는다 (D-25).
    var glyphOffset: CGFloat {
        guard usesAutoLineHeight else { return 0 }
        let figmaAscender = size * Self.typoAscender
        let figmaContentHeight = size * (Self.typoAscender + Self.typoDescender)
        return (figmaAscender - font.ascender) - (figmaContentHeight - font.lineHeight) / 2
    }

    /// Noto Sans KR의 OS/2 typo 지표(글자 크기 대비). `NotoSansKR-Variable.ttf`의 typoAscender 880 · typoDescender -120 (unitsPerEm 1000)이다.
    private static let typoAscender: CGFloat = 0.88
    private static let typoDescender: CGFloat = 0.12
}

extension View {
    /// 상세 화면 글자 역할의 글꼴 · 자간 · 행간 · 색을 적용한다.
    /// 줄 사이와 위아래 여백을 `lineGap`만큼 더하거나(음수면 빼서) 한 줄 높이를 시안 행간에 맞춘다.
    /// SwiftUI는 음수 줄 간격을 무시하므로, 여러 줄일 때도 행간이 기본 줄 높이보다 작아야 하는 글자는
    /// `PopupDetailLabel`로 그린다 (D-23).
    func popupDetailText(_ text: PopupDetailText) -> some View {
        let gap = text.lineGap
        return font(Font(text.font))
            .tracking(text.tracking)
            .lineSpacing(gap)
            .padding(.vertical, gap / 2)
            .offset(y: text.glyphOffset)
            .foregroundStyle(text.color)
    }
}

extension PopupDetailText {
    /// UILabel로 그릴 때의 글자 속성. 줄 높이를 시안 행간으로 고정한다.
    /// UIKit도 줄 높이를 줄일 때 위아래를 반씩 깎아, SwiftUI 글자(`popupDetailText`)와 같은 높이에 글자를 그린다(테스트로 확인).
    /// 한국어는 띄어쓰기 단위로 줄을 바꾼다(`.standard`). 시안도 단어 단위로 줄을 바꾼다.
    func attributedString(_ string: String) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.minimumLineHeight = lineHeight
        paragraph.maximumLineHeight = lineHeight
        paragraph.lineBreakStrategy = .standard
        return NSAttributedString(string: string, attributes: [
            .font: font,
            .kern: tracking,
            .foregroundColor: UIColor(color),
            .paragraphStyle: paragraph,
        ])
    }
}

/// 여러 줄에서도 줄 높이가 시안 행간과 같아야 하는 글자를 UILabel로 그린다.
/// SwiftUI는 음수 줄 간격을 무시해서, 시안 행간(36)이 글꼴 기본 줄 높이(37.65)보다 작은 팝업 이름이 두 줄이면
/// 시안보다 높아진다. UILabel은 문단 스타일로 줄 높이를 고정할 수 있다 (D-23).
struct PopupDetailLabel: UIViewRepresentable {
    let text: String
    let style: PopupDetailText
    /// 0이면 줄 수 제한이 없다. 넘치면 마지막 줄 끝을 "…"로 줄인다.
    var lineLimit: Int = 0

    func makeUIView(context: Context) -> UILabel {
        let label = UILabel()
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return label
    }

    func updateUIView(_ label: UILabel, context: Context) {
        label.attributedText = style.attributedString(text)
        label.numberOfLines = lineLimit
        label.lineBreakMode = .byTruncatingTail
    }

    /// 받은 너비 안에서 줄을 바꾼 높이를 돌려준다. 너비를 안 주면 한 줄 너비다.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView label: UILabel, context: Context) -> CGSize? {
        let proposedWidth = proposal.width.flatMap { $0.isFinite ? $0 : nil }
        let fitting = label.sizeThatFits(
            CGSize(width: proposedWidth ?? .greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        )
        return CGSize(width: proposedWidth ?? fitting.width, height: fitting.height)
    }
}
