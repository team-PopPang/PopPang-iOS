import Core
import ComposableArchitecture
import Domain
import DSKit
import SwiftUI
import UIKit

/// 팝업 상세 화면. 섹션은 디자인 순서대로 대표 이미지, 이름, 방문 정보, 소개, SNS, 카드 목록이고 하단에 공유 · 찜 막대가 붙는다.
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
                content(detail)
            case .notFound:
                notFoundView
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
                Text("복사되었습니다.", bundle: .module)
                    .ppTextStyle(.body3)
                    .foregroundStyle(PPColor.textPrimary)
                    .frame(width: 200, height: 30)
                    .background(PPColor.background)
                    .clipShape(RoundedRectangle(cornerRadius: PPRadius.medium))
                    .applyShadow(color: PPColor.textStrong, alpha: 0.1, x: 0, y: 2, blur: 6)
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

    private func content(_ detail: PopupDetail) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        PopupHeroImageSection(
                            detail: detail,
                            isAdmin: isAdmin,
                            topInset: proxy.safeAreaInsets.top,
                            onDeactivate: { showDeactivateAlert = true }
                        )

                        PopupTitleSection(detail: detail)
                            .padding(.horizontal, PopupDetailLayout.horizontalPadding)
                            .padding(.vertical, PopupDetailLayout.titleVerticalPadding)

                        PopupDetailDivider()

                        PopupVisitInfoSection(detail: detail) {
                            withAnimation { showingCopyToast = true }
                        }
                        .padding(.horizontal, PopupDetailLayout.horizontalPadding)
                        .padding(.top, PPSpacing.s12)
                        .padding(.bottom, PopupDetailLayout.visitInfoBottomPadding)

                        if PopupIntroSection.isVisible(detail) {
                            PopupDetailSectionBand()
                            PopupIntroSection(detail: detail)
                                .padding(.horizontal, PopupDetailLayout.horizontalPadding)
                                .padding(.top, PopupDetailLayout.introTopPadding)
                                .padding(.bottom, PopupDetailLayout.introBottomPadding)
                        }

                        if let sourceLink = detail.sourceLink {
                            PopupDetailSectionBand()
                            PopupSourceSection(link: sourceLink)
                                .padding(.horizontal, PopupDetailLayout.horizontalPadding)
                                .padding(.top, PopupDetailLayout.sourceTopPadding)
                                .padding(.bottom, PopupDetailLayout.sourceBottomPadding)
                        }

                        cardLists

                        // 하단 막대는 화면 아래 끝부터 잰 높이라 안전 영역을 더하지 않는다.
                        Spacer()
                            .frame(height: Self.bottomBarReservedHeight)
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
                    onToggleLike: {
                        store.send(.toggleLike)
                    }
                )
                .ignoresSafeArea(.container, edges: .bottom)
            }
        }
        .background(PPColor.background)
    }

    /// 비슷한 팝업과 근처 팝업. 하나라도 있으면 그 위에 구분 띠를 하나 두고, 두 섹션 사이에는 띠 없이 여백만 둔다 (R12, R13).
    /// 시안은 섹션마다 위아래 여백이 28이라 두 섹션 사이는 56이다 (2432:8920, 2432:8933).
    @ViewBuilder
    private var cardLists: some View {
        if store.relatedPopupList.isEmpty == false || store.nearbyPopupList.isEmpty == false {
            PopupDetailSectionBand()

            VStack(alignment: .leading, spacing: PopupDetailLayout.cardListVerticalPadding * 2) {
                PopupCardListSection(
                    kind: .related,
                    popups: store.relatedPopupList,
                    onSelect: { store.send(.popupTapped(popupUuid: $0)) },
                    onMore: { store.send(.moreTapped(.related)) }
                )

                PopupCardListSection(
                    kind: .nearby,
                    popups: store.nearbyPopupList,
                    onSelect: { store.send(.popupTapped(popupUuid: $0)) },
                    onMore: { store.send(.moreTapped(.nearby)) }
                )
            }
            .padding(.vertical, PopupDetailLayout.cardListVerticalPadding)
        }
    }

    /// 하단 공유 · 찜 막대에 가리지 않게 스크롤 끝에 남기는 높이
    private static let bottomBarReservedHeight: CGFloat = PopupDetailBottomBar.height

    /// 없는 팝업일 때 (스펙 D-8). 서버 오류·네트워크 실패는 로딩을 보여 주며 계속 다시 요청한다 (D-10).
    private var notFoundView: some View {
        VStack(spacing: 16) {
            Image(systemName: "questionmark.circle")
                .font(.system(size: 40, weight: .regular))
                .foregroundStyle(Color.mainGray)

            Text("팝업을 찾을 수 없어요", bundle: .module, comment: "Popup detail failed: the popup no longer exists")
                .font(Font(UIFont.scdream(.medium, size: 16)))
                .foregroundStyle(Color.mainBlack)
                .multilineTextAlignment(.center)

            Button {
                dismiss()
            } label: {
                Text("뒤로 가기", bundle: .module, comment: "Button that leaves the popup detail when the popup no longer exists")
                    .font(Font(UIFont.scdream(.medium, size: 14)))
                    .foregroundStyle(Color.subWhite)
                    .padding(.horizontal, 20)
                    .frame(height: 40)
                    .background(Capsule().fill(Color.mainOrange))
            }
            .buttonStyle(PressableButtonStyle())
        }
        .padding(.horizontal, .contentPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.mainWhite)
    }
}

/// 이름과 방문 정보 사이의 가는 선
private struct PopupDetailDivider: View {
    var body: some View {
        Rectangle()
            .fill(PPColor.divider)
            .frame(height: 1)
    }
}

/// 섹션 사이의 굵은 회색 띠 (Figma 2432:8898)
struct PopupDetailSectionBand: View {
    var body: some View {
        Rectangle()
            .fill(PopupDetailColor.sectionBand)
            .frame(height: PopupDetailLayout.sectionBandHeight)
    }
}

/// 하단 공유 · 찜 막대. 흰 배경 위에 가는 선을 두고, 큰 주황 공유 버튼과 찜 하트 · 찜 수를 둔다 (Figma 2432:8946).
/// 시안처럼 화면 아래 끝에서 30 위에 버튼을 둔다. 그래서 화면은 이 막대를 아래 안전 영역까지 펼친다.
private struct PopupDetailBottomBar: View {
    let detail: PopupDetail
    let onShare: () -> Void
    let onToggleLike: () -> Void

    private static let buttonHeight: CGFloat = 60
    private static let heartSize: CGFloat = 30
    /// 화면 아래 끝부터 막대가 차지하는 높이. 스크롤 끝 여백도 이 값을 쓴다.
    static let height: CGFloat = PopupDetailLayout.bottomBarTopPadding + buttonHeight + PopupDetailLayout.bottomBarBottomPadding

    var body: some View {
        HStack(spacing: PPSpacing.s12) {
            Button(action: onShare) {
                Text("친구에게 공유하기", bundle: .module)
                    .popupDetailText(.share)
                    .frame(maxWidth: .infinity, minHeight: Self.buttonHeight)
                    .background(
                        RoundedRectangle(cornerRadius: PopupDetailLayout.shareCornerRadius)
                            .fill(PPColor.brandStrong)
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())

            VStack(spacing: PPSpacing.s4 / 2) {
                Button(action: onToggleLike) {
                    DSKitResource.image(detail.isFavorited ? "favorite_fill" : "favorite")
                        .renderingMode(.template)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: Self.heartSize, height: Self.heartSize)
                        .foregroundStyle(detail.isFavorited ? PPColor.brand : PPColor.textPrimary)
                }
                .buttonStyle(PressableButtonStyle())

                Text(verbatim: "\(detail.favoriteCount)")
                    .popupDetailText(.favoriteCount)
            }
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

/// 흰 원형 뒤로가기 버튼(44pt, Figma 2432:8831). 스크롤해도 상단 바에 고정된다 (R18, Q7).
///
/// 툴바 항목은 `ppToolbar`로 붙여 iOS 26 유리 배경을 끈다. 툴바 내용 안에서 `if #available`로 분기하지 않는다
/// (`architecture.md`의 툴바 규칙).
private struct PopupDetailBackButtonModifier: ViewModifier {
    let onBack: () -> Void

    static let size: CGFloat = 44
    private static let iconSize: CGFloat = 24

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(true)
            .navigationBarTitleDisplayMode(.inline)
            .ppToolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: onBack) {
                        PopupDetailIcon.back.image(size: Self.iconSize)
                            .foregroundStyle(PPColor.textPrimary)
                            .frame(width: Self.size, height: Self.size)
                            .background(Circle().fill(PPColor.background))
                            .applyShadow(color: PPColor.textStrong, alpha: 0.08, x: 0, y: 2, blur: 10)
                    }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityLabel(Text("뒤로 가기", bundle: .module))
                }
            }
    }
}

private extension View {
    func popupDetailBackButton(onBack: @escaping () -> Void) -> some View {
        modifier(PopupDetailBackButtonModifier(onBack: onBack))
    }
}
