import Core
import ComposableArchitecture
import Domain
import DSKit
import SwiftUI
import UIKit

/// 팝업 상세 화면. 섹션은 디자인 순서대로 대표 이미지, 이름, 방문 정보, SNS, 소개, 카드 목록이고 하단에 공유 · 찜 막대가 붙는다.
///
/// 카드 선택 · 더보기 · 비활성화 완료는 모두 `store` action으로 보내고, 상세를 연 스택이 delegate를 받아 화면을 바꾼다.
public struct PopupDetailFeatureView: View {
    @Environment(\.dismiss) private var dismiss

    @Bindable var store: StoreOf<PopupDetailFeature>
    @State private var showDeactivateAlert = false
    @State private var showingCopyToast = false

    private let isAdmin: Bool
    private let hidesSystemTabBar: Bool

    public init(
        store: StoreOf<PopupDetailFeature>,
        isAdmin: Bool = false,
        hidesSystemTabBar: Bool = true
    ) {
        self.store = store
        self.isAdmin = isAdmin
        self.hidesSystemTabBar = hidesSystemTabBar
    }

    public init(
        popupUuid: String = Popup.popupMock.popupUuid,
        isAdmin: Bool = false,
        hidesSystemTabBar: Bool = true
    ) {
        self.init(
            store: Store(
                initialState: PopupDetailFeature.State(popupUuid: popupUuid)
            ) {
                PopupDetailFeature()
            },
            isAdmin: isAdmin,
            hidesSystemTabBar: hidesSystemTabBar
        )
    }

    public var body: some View {
        Group {
            switch store.detailState {
            case .loading:
                PopupDetailSkeletonView()
            case .loaded(let detail):
                PopupDetailContentView(
                    detail: detail,
                    isAdmin: isAdmin,
                    relatedPopupList: store.relatedPopupList,
                    nearbyPopupList: store.nearbyPopupList,
                    onDeactivate: { showDeactivateAlert = true },
                    onCopyAddress: { withAnimation { showingCopyToast = true } },
                    onToggleLike: { store.send(.toggleLike) },
                    onSelectPopup: { store.send(.popupTapped(popupUuid: $0)) },
                    onMore: { store.send(.moreTapped($0)) }
                )
            case .notFound:
                PopupNotFoundView(onBack: { dismiss() })
            }
        }
        .if(hidesSystemTabBar) {
            $0.toolbar(.hidden, for: .tabBar)
        }
        .onAppear {
            store.send(.onAppear)
        }
        .popupDetailBackButton {
            dismiss()
        }
        .overlay(alignment: .top) {
            if showingCopyToast {
                PopupCopyToast()
                    .padding(.top, PPSpacing.s15)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .onChange(of: showingCopyToast) { _, isPresented in
            guard isPresented else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                withAnimation {
                    showingCopyToast = false
                }
            }
        }
        .alert(Text("팝업 비활성화", bundle: .module), isPresented: $showDeactivateAlert) {
            Button(String(localized: "취소", bundle: .module), role: .cancel) {}

            Button(String(localized: "비활성화", bundle: .module), role: .destructive) {
                store.send(.deactivatePopup)
            }
        } message: {
            Text("정말로 이 팝업을 비활성화하시겠습니까?\n비활성화된 팝업은 사용자에게 노출되지 않습니다.", bundle: .module)
        }
    }
}

/// 불러온 상세 내용. 섹션을 디자인 순서로 쌓고, 아래에 공유 · 찜 막대를 띄운다.
/// 화면에 필요한 값과 이벤트 closure만 받는다. 이벤트는 부모가 store action이나 화면 상태로 바꾼다.
private struct PopupDetailContentView: View {
    let detail: PopupDetail
    let isAdmin: Bool
    let relatedPopupList: [Popup]
    let nearbyPopupList: [Popup]
    let onDeactivate: () -> Void
    let onCopyAddress: () -> Void
    let onToggleLike: () -> Void
    let onSelectPopup: (_ popupUuid: String) -> Void
    let onMore: (PopupCollectionKind) -> Void

    var body: some View {
        let showsIntro = PopupIntroSection.isVisible(detail)
        let showsCardLists = relatedPopupList.isEmpty == false || nearbyPopupList.isEmpty == false

        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        PopupHeroImageSection(
                            detail: detail,
                            isAdmin: isAdmin,
                            topInset: proxy.safeAreaInsets.top,
                            onDeactivate: onDeactivate
                        )

                        PopupTitleSection(detail: detail)
                            .padding(.horizontal, PopupDetailLayout.horizontalPadding)
                            .padding(.vertical, PopupDetailLayout.titleVerticalPadding)

                        PopupDetailDivider()

                        PopupVisitInfoSection(detail: detail, onCopyAddress: onCopyAddress)
                            .padding(.horizontal, PopupDetailLayout.horizontalPadding)
                            .padding(.top, PPSpacing.s12)
                            .padding(.bottom, PopupDetailLayout.visitInfoBottomPadding)

                        // 띠는 시안처럼 방문 정보 아래(16)와 SNS 아래(8)에만 둔다. 소개와 카드 목록 사이에는 여백만 있다 (D-28).
                        if detail.sourceLink != nil || showsIntro || showsCardLists {
                            PopupDetailSectionBand(height: PopupDetailLayout.visitInfoBandHeight)
                        }

                        if let sourceLink = detail.sourceLink {
                            PopupSourceSection(link: sourceLink)
                                .padding(.horizontal, PopupDetailLayout.horizontalPadding)
                                .padding(.top, PopupDetailLayout.sourceTopPadding)
                                .padding(.bottom, PopupDetailLayout.sourceBottomPadding)

                            if showsIntro || showsCardLists {
                                PopupDetailSectionBand()
                            }
                        }

                        if showsIntro {
                            PopupIntroSection(detail: detail)
                                .padding(.horizontal, PopupDetailLayout.horizontalPadding)
                                .padding(.top, PopupDetailLayout.introTopPadding)
                                .padding(.bottom, PopupDetailLayout.introBottomPadding)
                        }

                        if showsCardLists {
                            PopupCardListsSection(
                                relatedPopupList: relatedPopupList,
                                nearbyPopupList: nearbyPopupList,
                                onSelectPopup: onSelectPopup,
                                onMore: onMore
                            )
                        }

                        // 하단 막대는 화면 아래 끝부터 잰 높이라 안전 영역을 더하지 않는다.
                        // 하단 공유 · 찜 막대에 가리지 않게 스크롤 끝에 이 높이를 남긴다.
                        Spacer()
                            .frame(height: PopupDetailBottomBar.height)
                    }
                }
                // 사진을 상단 바 아래까지 깔기 때문에, 상단 바 아래 흐린 가장자리 효과가 사진을 흐린 띠로 덮지 않게 끈다.
                .ppScrollEdgeEffectHidden(for: .top)
                .ignoresSafeArea()

                PopupDetailBottomBar(
                    detail: detail,
                    onShare: {
                        KakaoShareManager.shared.shareAppOnly(
                            title: detail.name,
                            description: detail.captionSummary,
                            imageUrl: detail.imageUrlList.first ?? "",
                            popupId: detail.popupUuid
                        )
                    },
                    onToggleLike: onToggleLike
                )
                .ignoresSafeArea(.container, edges: .bottom)
            }
        }
        .background(PPColor.background)
    }
}

/// 비슷한 팝업과 근처 팝업. 둘 중 하나라도 있을 때만 부른다. 두 섹션 사이에는 띠 없이 여백만 둔다 (R12, R13).
/// 시안은 섹션마다 위아래 여백이 28이라 두 섹션 사이는 56이다 (2432:8920, 2432:8933).
private struct PopupCardListsSection: View {
    let relatedPopupList: [Popup]
    let nearbyPopupList: [Popup]
    let onSelectPopup: (_ popupUuid: String) -> Void
    let onMore: (PopupCollectionKind) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: PopupDetailLayout.cardListVerticalPadding * 2) {
            PopupCardListSection(
                kind: .related,
                popups: relatedPopupList,
                onSelect: onSelectPopup,
                onMore: { onMore(.related) }
            )

            PopupCardListSection(
                kind: .nearby,
                popups: nearbyPopupList,
                onSelect: onSelectPopup,
                onMore: { onMore(.nearby) }
            )
        }
        .padding(.vertical, PopupDetailLayout.cardListVerticalPadding)
    }
}

/// 없는 팝업일 때 (스펙 D-8). 서버 오류·네트워크 실패는 로딩을 보여 주며 계속 다시 요청한다 (D-10).
private struct PopupNotFoundView: View {
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "questionmark.circle")
                .font(.system(size: 40, weight: .regular))
                .foregroundStyle(Color.mainGray)

            Text("팝업을 찾을 수 없어요", bundle: .module, comment: "Popup detail failed: the popup no longer exists")
                .font(Font(UIFont.scdream(.medium, size: 16)))
                .foregroundStyle(Color.mainBlack)
                .multilineTextAlignment(.center)

            PopupNotFoundBackButton(action: onBack)
        }
        .padding(.horizontal, .contentPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.mainWhite)
    }
}

/// 없는 팝업 화면의 주황 "뒤로 가기" 버튼
private struct PopupNotFoundBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("뒤로 가기", bundle: .module, comment: "Button that leaves the popup detail when the popup no longer exists")
                .font(Font(UIFont.scdream(.medium, size: 14)))
                .foregroundStyle(Color.subWhite)
                .padding(.horizontal, 20)
                .frame(height: 40)
                .background(Capsule().fill(Color.mainOrange))
        }
        .buttonStyle(PressableButtonStyle())
    }
}

/// 주소를 복사했을 때 위에 잠깐 뜨는 "복사되었습니다." 알림
private struct PopupCopyToast: View {
    var body: some View {
        Text("복사되었습니다.", bundle: .module)
            .ppTextStyle(.body3)
            .foregroundStyle(PPColor.textPrimary)
            .frame(width: 200, height: 30)
            .background(PPColor.background)
            .clipShape(RoundedRectangle(cornerRadius: PPRadius.medium))
            .applyShadow(color: PPColor.textStrong, alpha: 0.1, x: 0, y: 2, blur: 6)
    }
}

/// 이름과 방문 정보 사이의 가는 선. 로딩 스켈레톤도 같은 선을 쓴다.
struct PopupDetailDivider: View {
    var body: some View {
        Rectangle()
            .fill(PPColor.divider)
            .frame(height: 1)
    }
}

/// 섹션 사이의 굵은 회색 띠 (Figma 2432:8898). 방문 정보 아래 띠만 두 배로 두껍다.
struct PopupDetailSectionBand: View {
    var height: CGFloat = PopupDetailLayout.sectionBandHeight

    var body: some View {
        Rectangle()
            .fill(PopupDetailColor.sectionBand)
            .frame(height: height)
    }
}

/// 하단 공유 · 찜 막대. 흰 배경 위에 가는 선을 두고, 큰 주황 공유 버튼과 찜 하트 · 찜 수를 둔다 (Figma 2432:8946).
/// 시안처럼 화면 아래 끝에서 30 위에 버튼을 둔다. 그래서 화면은 이 막대를 아래 안전 영역까지 펼친다.
private struct PopupDetailBottomBar: View {
    let detail: PopupDetail
    let onShare: () -> Void
    let onToggleLike: () -> Void

    /// 화면 아래 끝부터 막대가 차지하는 높이. 스크롤 끝 여백도 이 값을 쓴다.
    static let height: CGFloat = PopupDetailLayout.bottomBarTopPadding + PopupShareButton.height + PopupDetailLayout.bottomBarBottomPadding

    var body: some View {
        HStack(spacing: PPSpacing.s12) {
            PopupShareButton(action: onShare)
            PopupFavoriteButton(
                isFavorited: detail.isFavorited,
                favoriteCount: detail.favoriteCount,
                action: onToggleLike
            )
        }
        .padding(.top, PopupDetailLayout.bottomBarTopPadding)
        .padding(.bottom, PopupDetailLayout.bottomBarBottomPadding)
        .padding(.horizontal, PopupDetailLayout.horizontalPadding)
        .background(PPColor.background)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(PPColor.divider)
                .frame(height: 1)
        }
    }
}

/// 큰 주황 "친구에게 공유하기" 버튼 (높이 60, 모서리 14, Figma 2432:8946)
private struct PopupShareButton: View {
    let action: () -> Void

    static let height: CGFloat = 60

    var body: some View {
        Button(action: action) {
            Text("친구에게 공유하기", bundle: .module)
                .popupDetailText(.share)
                .frame(maxWidth: .infinity, minHeight: Self.height)
                .background(
                    RoundedRectangle(cornerRadius: PopupDetailLayout.shareCornerRadius)
                        .fill(PPColor.brandStrong)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }
}

/// 찜 하트 버튼과 그 아래 찜 수. 빈 하트는 시안 아이콘(2432:8950)이고, 찜했으면 주황 채운 하트다.
/// 시안에 채운 하트가 없어서 채운 하트는 다른 화면과 같은 DSKit 이미지를 쓴다.
private struct PopupFavoriteButton: View {
    let isFavorited: Bool
    let favoriteCount: Int
    let action: () -> Void

    private static let heartSize: CGFloat = 30

    var body: some View {
        VStack(spacing: PPSpacing.s4 / 2) {
            Button(action: action) {
                if isFavorited {
                    DSKitResource.image("favorite_fill")
                        .renderingMode(.template)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: Self.heartSize, height: Self.heartSize)
                        .foregroundStyle(PPColor.brand)
                } else {
                    PopupDetailIconImage(icon: .heart, size: Self.heartSize)
                        .foregroundStyle(PPColor.textPrimary)
                }
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel(isFavorited ? Text("찜 해제", bundle: .module) : Text("찜하기", bundle: .module))

            Text(verbatim: "\(favoriteCount)")
                .popupDetailText(.favoriteCount)
        }
    }
}

/// 흰 원형 뒤로가기 버튼(44pt, Figma 2432:8831). 스크롤해도 상단 바에 고정된다 (R18, Q7).
///
/// 툴바 항목은 `ppToolbar`로 붙여 iOS 26 유리 배경을 끈다. 툴바 내용 안에서 `if #available`로 분기하지 않는다
/// (`architecture.md`의 툴바 규칙).
private struct PopupDetailBackButtonModifier: ViewModifier {
    let onBack: () -> Void

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(true)
            .navigationBarTitleDisplayMode(.inline)
            .ppToolbar {
                ToolbarItem(placement: .topBarLeading) {
                    PopupDetailBackButton(action: onBack)
                }
            }
    }
}

/// 흰 원 안의 뒤로가기 아이콘 버튼 (44, Figma 2432:8831)
private struct PopupDetailBackButton: View {
    let action: () -> Void

    private static let size: CGFloat = 44
    private static let iconSize: CGFloat = 24

    var body: some View {
        Button(action: action) {
            PopupDetailIconImage(icon: .back, size: Self.iconSize)
                .foregroundStyle(PopupDetailColor.backIcon)
                .frame(width: Self.size, height: Self.size)
                .background(Circle().fill(PPColor.background))
                .applyShadow(color: PPColor.textStrong, alpha: 0.08, x: 0, y: 2, blur: 10)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(Text("뒤로 가기", bundle: .module))
    }
}

private extension View {
    func popupDetailBackButton(onBack: @escaping () -> Void) -> some View {
        modifier(PopupDetailBackButtonModifier(onBack: onBack))
    }
}
