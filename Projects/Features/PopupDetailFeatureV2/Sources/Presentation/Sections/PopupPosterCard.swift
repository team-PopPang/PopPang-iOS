import Domain
import DSKit
import Kingfisher
import SwiftUI

/// 비슷한 팝업 · 근처 팝업 · 더보기 목록이 함께 쓰는 카드. 포스터, 회색 카테고리 칩(첫 값), 이름 한 줄, "MM.dd ~ MM.dd"를 보여 준다.
/// 모양은 Figma 상세 시안의 `PopupCard/Poster`(2432:8930)를 따른다.
struct PopupPosterCard: View {
    let popup: Popup
    /// 가로 목록에서는 고정 너비, 2열 목록에서는 `nil`로 칸을 채운다.
    var width: CGFloat? = Self.carouselWidth

    /// 가로 목록 카드 너비. Android 상세 카드(150dp)와 같다.
    static let carouselWidth: CGFloat = 150
    /// 포스터 가로 : 세로 = 3 : 4 (Android 150 × 200dp)
    static let posterAspectRatio: CGFloat = 3 / 4

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear
                .aspectRatio(Self.posterAspectRatio, contentMode: .fit)
                .overlay {
                    KFImage(URL(string: popup.imageUrlList.first ?? ""))
                        .placeholder { PPColor.backgroundSecondary }
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                }
                .clipShape(RoundedRectangle(cornerRadius: PPRadius.medium))
                .overlay(
                    // 밝은 포스터도 배경과 구분되게 아주 옅은 테두리를 두른다.
                    RoundedRectangle(cornerRadius: PPRadius.medium)
                        .stroke(PPColor.textStrong.opacity(0.04), lineWidth: 1)
                )

            if let category = popup.recommendList.first {
                PopupCardCategoryChip(text: category)
                    .padding(.top, PPSpacing.s12)
            }

            Text(popup.name)
                .popupDetailText(.cardName)
                .foregroundStyle(PPColor.textPrimary)
                .lineLimit(1)
                .padding(.top, popup.recommendList.isEmpty ? PPSpacing.s12 : PPSpacing.s10)

            Text(PopupDetailFormat.cardPeriod(start: popup.startDate, end: popup.endDate))
                .popupDetailText(.cardPeriod)
                .foregroundStyle(PPColor.textSecondary)
                .lineLimit(1)
                .padding(.top, PPSpacing.s4)
        }
        .frame(width: width, alignment: .leading)
        .frame(maxWidth: width == nil ? .infinity : nil, alignment: .leading)
        .contentShape(Rectangle())
    }
}

/// 카드의 회색 카테고리 칩. 상세 제목 위의 주황 칩(`PopupCategoryTag`)과 구분한다.
private struct PopupCardCategoryChip: View {
    let text: String

    var body: some View {
        Text(text)
            .popupDetailText(.cardChip)
            .foregroundStyle(PPColor.textSecondary)
            .lineLimit(1)
            .padding(.vertical, PPSpacing.s4)
            .padding(.horizontal, PPSpacing.s8)
            .background(
                RoundedRectangle(cornerRadius: PPRadius.small)
                    .fill(PPColor.divider)
            )
    }
}

#Preview {
    HStack(alignment: .top, spacing: PPSpacing.s12) {
        PopupPosterCard(popup: .popupMock)
        PopupPosterCard(popup: .popupMock2)
    }
    .padding()
}
