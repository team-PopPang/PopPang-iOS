import Domain
import DSKit
import SwiftUI

/// "팝업 소개" 제목과 본문, 추천 대상 카드. 본문과 추천 대상이 둘 다 비면 섹션을 그리지 않는다 (R9, R10).
struct PopupIntroSection: View {
    let detail: PopupDetail

    var body: some View {
        if Self.isVisible(detail) {
            VStack(alignment: .leading, spacing: PopupDetailLayout.introSpacing) {
                Text("팝업 소개", bundle: .module)
                    .popupDetailText(.sectionTitle)

                if detail.captionSummary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
                    Text(detail.captionSummary)
                        .popupDetailText(.body)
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

/// "이런 분께 추천해요" 테두리 카드. 문구 형식을 아직 몰라서 받은 글자는 바꾸지 않고, 줄마다 항목 하나로 보여 준다 (D-13, D-23).
/// 제목은 작은 회색 글자, 항목은 진한 글자이고, 시안처럼 제목과 항목 사이마다 8을 띄운다 (Figma 2432:8902).
struct PopupRecommendedAudienceCard: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: PPSpacing.s8) {
            Text("이런 분께 추천해요", bundle: .module)
                .popupDetailText(.recommendTitle)
            ForEach(Array(Self.items(from: text).enumerated()), id: \.offset) { _, item in
                Text(item)
                    .popupDetailText(.recommendItem)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        // 시안은 테두리(1)도 크기에 넣어서 안쪽 여백이 테두리만큼 더 크다.
        .padding(.vertical, PopupDetailLayout.recommendBoxVerticalPadding + PopupDetailLayout.borderWidth)
        .padding(.horizontal, PopupDetailLayout.recommendBoxHorizontalPadding + PopupDetailLayout.borderWidth)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(
            RoundedRectangle(cornerRadius: PopupDetailLayout.recommendBoxCornerRadius)
                .strokeBorder(PopupDetailColor.recommendBoxBorder, lineWidth: PopupDetailLayout.borderWidth)
        )
    }

    /// 받은 문구를 줄마다 항목 하나로 나눈다. 빈 줄은 버린다.
    static func items(from text: String) -> [String] {
        text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.isEmpty == false }
    }
}

#Preview {
    PopupRecommendedAudienceCard(text: "전시를 좋아하는 분\n주말에 성수를 찾는 분")
        .padding()
}
