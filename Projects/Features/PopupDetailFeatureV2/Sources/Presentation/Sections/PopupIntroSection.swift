import Domain
import DSKit
import SwiftUI

/// "팝업 소개" 제목과 본문, 추천 대상 카드. 본문과 추천 대상이 둘 다 비면 섹션을 그리지 않는다 (R9, R10).
struct PopupIntroSection: View {
    let detail: PopupDetail

    var body: some View {
        if Self.isVisible(detail) {
            VStack(alignment: .leading, spacing: PPSpacing.s12) {
                Text("팝업 소개", bundle: .module)
                    .ppTextStyle(.body1)
                    .foregroundStyle(PPColor.textPrimary)

                if detail.captionSummary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
                    Text(detail.captionSummary)
                        .ppTextStyle(.body1, weight: .regular)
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
struct PopupRecommendedAudienceCard: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: PPSpacing.s8) {
            Text("이런 분께 추천해요", bundle: .module)
                .ppTextStyle(.body2)
                .foregroundStyle(PPColor.textPrimary)
            Text(text)
                .ppTextStyle(.body3)
                .foregroundStyle(PPColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(PPSpacing.s15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(
            RoundedRectangle(cornerRadius: PPRadius.medium)
                .stroke(PPColor.border, lineWidth: 1)
        )
    }
}

#Preview {
    PopupRecommendedAudienceCard(text: "전시를 좋아하는 분\n주말에 성수를 찾는 분")
        .padding()
}
