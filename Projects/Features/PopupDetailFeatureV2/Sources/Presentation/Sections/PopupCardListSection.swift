import Domain
import DSKit
import SwiftUI

/// 상세 아래 카드 목록 섹션. 제목, "더보기", 가로 카드 목록이다. 목록이 비면 그리지 않는다 (R12, R13).
/// 가로 목록은 화면 끝까지 닿고, 제목과 첫 카드만 화면 좌우 여백만큼 들여 쓴다. "더보기"는 회색 글자와 › 아이콘이다.
struct PopupCardListSection: View {
    let kind: PopupCollectionKind
    let popups: [Popup]
    let onSelect: (_ popupUuid: String) -> Void
    let onMore: () -> Void

    var body: some View {
        if popups.isEmpty == false {
            VStack(alignment: .leading, spacing: PopupDetailLayout.cardListHeaderSpacing) {
                HStack {
                    Text(kind.title)
                        .popupDetailText(kind.titleText)
                    Spacer()
                    PopupMoreButton(action: onMore)
                }
                .padding(.horizontal, PopupDetailLayout.horizontalPadding)

                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: PPSpacing.s12) {
                        // 같은 팝업이 두 번 와도 화면이 깨지지 않게 순서로 구분한다.
                        ForEach(Array(popups.enumerated()), id: \.offset) { _, popup in
                            PopupPosterCardButton(popup: popup) {
                                onSelect(popup.popupUuid)
                            }
                        }
                    }
                }
                .contentMargins(.horizontal, PopupDetailLayout.horizontalPadding, for: .scrollContent)
            }
        }
    }
}

/// 회색 "더보기" 글자와 › 아이콘 버튼
private struct PopupMoreButton: View {
    let action: () -> Void

    /// › 아이콘 크기
    private static let iconSize: CGFloat = 16

    var body: some View {
        Button(action: action) {
            HStack(spacing: PPSpacing.s4 / 2) {
                Text("더보기", bundle: .module)
                    .popupDetailText(.more)
                PopupDetailIconImage(icon: .chevronRight, size: Self.iconSize)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(PopupDetailColor.muted)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }
}

/// 누르면 그 팝업 상세로 가는 포스터 카드
private struct PopupPosterCardButton: View {
    let popup: Popup
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            PopupPosterCard(popup: popup)
        }
        .buttonStyle(PressableButtonStyle())
    }
}

extension PopupCollectionKind {
    /// 섹션 제목이자 더보기 목록 화면의 제목
    var title: String {
        switch self {
        case .related:
            String(localized: "이런 팝업은 어때요?", bundle: .module)
        case .nearby:
            String(localized: "이 근처 다른 팝업", bundle: .module)
        }
    }

    /// 섹션 제목 글자 역할. 시안에서 "이 근처 다른 팝업"만 21pt다.
    var titleText: PopupDetailText {
        switch self {
        case .related: .sectionTitle
        case .nearby: .sectionTitleLarge
        }
    }
}

#Preview {
    PopupCardListSection(kind: .nearby, popups: [.popupMock, .popupMock2], onSelect: { _ in }, onMore: {})
        .padding(.vertical)
}
