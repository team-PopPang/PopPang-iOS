import DSKit
import SwiftUI

/// 그리드에 보여 줄 팝업이 없을 때 그 자리에 놓는 안내
struct HomeGridNoticeCell: View {
    static let estimatedHeight: CGFloat = 140
    let notice: HomeGridNotice

    var body: some View {
        message
            .ppStyleFont(.scdream(.medium, size: 14))
            .foregroundStyle(Color.mainGray)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 60)
    }

    private var message: Text {
        switch notice {
        case .empty:
            Text("조건에 맞는 팝업이 없어요", bundle: .module)
        case .loadFailed:
            Text("팝업을 불러오지 못했어요. 잠시 후 다시 시도해 주세요.", bundle: .module)
        }
    }
}
