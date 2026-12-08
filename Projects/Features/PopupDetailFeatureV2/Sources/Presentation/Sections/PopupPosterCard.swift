import Domain
import DSKit
import Kingfisher
import SwiftUI

/// 비슷한 팝업 · 근처 팝업 · 더보기 목록이 함께 쓰는 카드. 포스터, 카테고리 칩(첫 값), 이름 한 줄, "MM.dd ~ MM.dd"를 보여 준다.
struct PopupPosterCard: View {
    let popup: Popup
    /// 가로 목록에서는 고정 너비, 2열 목록에서는 `nil`로 칸을 채운다.
    var width: CGFloat? = Self.carouselWidth

    /// 가로 목록 카드 너비. Android 상세 카드(150dp)와 같다.
    static let carouselWidth: CGFloat = 150
    /// 포스터 가로 : 세로 = 3 : 4 (Android 150 × 200dp)
    static let posterAspectRatio: CGFloat = 3 / 4

    var body: some View {
        VStack(alignment: .leading, spacing: PPSpacing.s5) {
            Color.clear
                .aspectRatio(Self.posterAspectRatio, contentMode: .fit)
                .overlay {
                    KFImage(URL(string: popup.imageUrlList.first ?? ""))
                        .placeholder { PPColor.backgroundSecondary }
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                }
                .clipShape(RoundedRectangle(cornerRadius: PPRadius.medium))

            if let category = popup.recommendList.first {
                PopupCategoryTag(text: category)
                    .padding(.top, PPSpacing.s5)
            }

            Text(popup.name)
                .ppTextStyle(.body3, weight: .medium)
                .foregroundStyle(PPColor.textPrimary)
                .lineLimit(1)

            Text(PopupDetailFormat.cardPeriod(start: popup.startDate, end: popup.endDate))
                .ppTextStyle(.caption1)
                .foregroundStyle(PPColor.textSecondary)
                .lineLimit(1)
        }
        .frame(width: width, alignment: .leading)
        .frame(maxWidth: width == nil ? .infinity : nil, alignment: .leading)
        .contentShape(Rectangle())
    }
}

#Preview {
    HStack(alignment: .top, spacing: PPSpacing.s10) {
        PopupPosterCard(popup: .popupMock)
        PopupPosterCard(popup: .popupMock2)
    }
    .padding()
}
