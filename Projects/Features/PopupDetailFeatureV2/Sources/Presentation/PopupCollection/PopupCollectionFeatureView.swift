import ComposableArchitecture
import Domain
import DSKit
import PopPangListKit
import SwiftUI

/// 더보기 목록 화면. 가운데 제목(섹션 제목)과 뒤로가기, 2열 카드 목록이다.
public struct PopupCollectionFeatureView: View {
    @Environment(\.dismiss) private var dismiss

    let store: StoreOf<PopupCollectionFeature>
    private let hidesSystemTabBar: Bool

    /// 카드 높이 추정값. 실제 높이는 셀이 너비에 맞춰 잰다.
    private static let estimatedCardHeight: CGFloat = 300

    /// - Parameter hidesSystemTabBar: 상세와 같은 값을 넘긴다. 탭 공통 스택은 `false`, 검색 스택은 `true`다.
    public init(store: StoreOf<PopupCollectionFeature>, hidesSystemTabBar: Bool = true) {
        self.store = store
        self.hidesSystemTabBar = hidesSystemTabBar
    }

    public var body: some View {
        PopPangList {
            PopPangListKit.Section(id: "popups") {
                For(store.popups, id: \.popupUuid) { popup in
                    PopupPosterCard(popup: popup, width: nil)
                }
                .didSelect { popup in
                    store.send(.popupTapped(popupUuid: popup.popupUuid))
                }
                .layoutMode(.flexibleHeight(estimatedHeight: Self.estimatedCardHeight))
            }
            .withSectionLayout(
                VerticalGridLayout(
                    numberOfItemsInRow: 2,
                    itemSpacing: PPSpacing.s15,
                    lineSpacing: PPSpacing.s24
                )
                .insets(.init(
                    top: PPSpacing.s20,
                    leading: PPSpacing.screenHorizontal,
                    bottom: PPSpacing.s24,
                    trailing: PPSpacing.screenHorizontal
                ))
            )
        }
        .background(PPColor.background)
        .ppBackNavigationBar(title: store.kind.title) {
            dismiss()
        }
        .if(hidesSystemTabBar) {
            $0.toolbar(.hidden, for: .tabBar)
        }
    }
}

#Preview {
    NavigationStack {
        PopupCollectionFeatureView(
            store: Store(initialState: PopupCollectionFeature.State(kind: .nearby, popups: [.popupMock, .popupMock2])) {
                PopupCollectionFeature()
            }
        )
    }
}
