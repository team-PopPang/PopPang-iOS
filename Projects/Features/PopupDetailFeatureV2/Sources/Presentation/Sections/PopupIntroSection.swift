import Domain
import DSKit
import SwiftUI

/// "팝업 소개" 제목과 본문, 추천 대상 카드. 본문과 추천 대상이 둘 다 비면 섹션을 그리지 않는다 (R9, R10).
struct PopupIntroSection: View {
    let detail: PopupDetail

    var body: some View {
        if Self.isVisible(detail) {
            VStack(alignment: .leading, spacing: PPSpacing.s15) {
                Text("팝업 소개", bundle: .module)
                    .popupDetailText(.sectionTitle)
                    .foregroundStyle(PPColor.textPrimary)

                if detail.captionSummary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
                    Text(detail.captionSummary)
                        .popupDetailText(.body)
                        .foregroundStyle(PPColor.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let audience = detail.recommendedAudience {
                    PopupRecommendedAudienceCard(text: audience)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    static func isVisible(_ detail: PopupDetail) -> Bool {
        detail.recommendedAudience != nil
            || detail.captionSummary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }
}

/// "이런 분께 추천해요" 테두리 카드. 문구 형식을 아직 몰라서 받은 그대로 한 덩어리로 보여 주고 줄바꿈만 살린다 (D-13).
/// 제목은 작은 회색 글자, 항목은 진한 글자다 (Figma 2432:8902).
struct PopupRecommendedAudienceCard: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: PPSpacing.s8) {
            Text("이런 분께 추천해요", bundle: .module)
                .popupDetailText(.recommendTitle)
                .foregroundStyle(PPColor.textSecondary)
            Text(text)
                .popupDetailText(.recommendItem)
                .foregroundStyle(PPColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, PPSpacing.s15)
        .padding(.horizontal, PPSpacing.s20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(
            RoundedRectangle(cornerRadius: PPRadius.large)
                .stroke(PPColor.divider, lineWidth: 1)
        )
    }
}

#Preview {
    PopupRecommendedAudienceCard(text: "전시를 좋아하는 분\n주말에 성수를 찾는 분")
        .padding()
}
