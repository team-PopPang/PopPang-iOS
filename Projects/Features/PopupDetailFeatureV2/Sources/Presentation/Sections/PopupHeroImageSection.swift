import Domain
import DSKit
import Kingfisher
import SwiftUI

/// 대표 이미지. 사진을 옆으로 넘기고, 왼쪽 아래에 조회수, 오른쪽 아래에 사진 번호, 관리자에게는 오른쪽 위에 비활성화 버튼을 보여 준다.
/// 위로 당기면 이미지가 늘어난다. 기본 페이지 점은 사진 번호와 겹치는 정보라 숨긴다 (D-9, D-10).
/// 높이와 배지 모양은 Figma 상세 시안(2432:8829)을 따른다.
struct PopupHeroImageSection: View {
    let detail: PopupDetail
    let isAdmin: Bool
    /// 상단 바 아래에 버튼을 두려고 받는 화면 위쪽 안전 영역 높이
    let topInset: CGFloat
    let onDeactivate: () -> Void

    @State private var selectedIndex = 0

    static let height: CGFloat = 340
    /// 조회수 · 사진 번호 배지 배경. 사진 위에서도 흰 글자가 읽히게 어둡게 깐다.
    private static let badgeBackground = PopupDetailColor.heroBadgeBackground

    var body: some View {
        GeometryReader { geo in
            let pull = max(0, geo.frame(in: .global).minY)

            ZStack(alignment: .bottom) {
                TabView(selection: $selectedIndex) {
                    ForEach(Array(detail.imageUrlList.enumerated()), id: \.offset) { index, imageUrl in
                        KFImage(URL(string: imageUrl))
                            .placeholder { PPColor.backgroundSecondary }
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geo.size.width, height: Self.height + pull)
                            .clipped()
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: Self.height + pull)
                .offset(y: -pull)

                HStack(alignment: .bottom) {
                    viewCountBadge
                    Spacer()
                    photoNumber
                }
                .padding(.horizontal, PopupDetailLayout.heroBadgeInset)
                .padding(.bottom, PopupDetailLayout.heroBadgeInset)
                .offset(y: -pull)
            }
            .frame(width: geo.size.width, height: Self.height, alignment: .top)
            .overlay(alignment: .topTrailing) {
                if isAdmin {
                    PopupDeactivateButton(action: onDeactivate)
                        .padding(.top, topInset + PPSpacing.s10)
                        .padding(.trailing, PPSpacing.screenHorizontal)
                        .offset(y: -pull)
                }
            }
        }
        .frame(height: Self.height)
        .onChange(of: detail.imageUrlList) { _, _ in
            selectedIndex = 0
        }
    }

    private var viewCountBadge: some View {
        HStack(spacing: PopupDetailLayout.viewCountBadgeSpacing) {
            PopupDetailIcon.eye.image(size: Self.badgeIconSize)
                .accessibilityHidden(true)
            Text("\(detail.viewCount)명이 봤어요", bundle: .module)
                .popupDetailText(.badge)
        }
        .foregroundStyle(PPColor.background)
        .padding(.vertical, PopupDetailLayout.heroBadgeVerticalPadding)
        .padding(.leading, PPSpacing.s12)
        .padding(.trailing, PopupDetailLayout.viewCountBadgeTrailingPadding)
        .background(Capsule().fill(Self.badgeBackground))
    }

    private static let badgeIconSize: CGFloat = 16

    /// 사진이 1장 이상이면 "현재 / 전체"를 보여 준다. 1장이어도 "1 / 1"이다.
    @ViewBuilder
    private var photoNumber: some View {
        let count = detail.imageUrlList.count
        if count > 0 {
            Text(verbatim: "\(min(selectedIndex, count - 1) + 1) / \(count)")
                .popupDetailText(.badge)
                .padding(.vertical, PopupDetailLayout.heroBadgeVerticalPadding)
                .padding(.horizontal, PPSpacing.s12)
                .background(Capsule().fill(Self.badgeBackground))
                .accessibilityLabel(Text("사진 \(min(selectedIndex, count - 1) + 1) / \(count)", bundle: .module))
        }
    }
}

/// 관리자에게만 보이는 팝업 비활성화 버튼
private struct PopupDeactivateButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("팝업 비활성화", bundle: .module)
                .ppTextStyle(.body2, weight: .bold)
                .foregroundStyle(PPColor.error)
                .padding(.vertical, PPSpacing.s8)
                .padding(.horizontal, PPSpacing.s12)
                .background(
                    RoundedRectangle(cornerRadius: PPRadius.medium)
                        .fill(PPColor.background.opacity(0.8))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: PPRadius.medium)
                        .stroke(PPColor.error, lineWidth: 1)
                )
        }
        .buttonStyle(PressableButtonStyle())
    }
}
