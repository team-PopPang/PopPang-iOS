import Domain
import DSKit
import Kingfisher
import SwiftUI

/// 대표 이미지. 사진을 옆으로 넘기고, 왼쪽 아래에 조회수, 오른쪽 아래에 사진 번호, 관리자에게는 오른쪽 위에 비활성화 버튼을 보여 준다.
/// 위로 당기면 이미지가 늘어난다. 기본 페이지 점은 사진 번호와 겹치는 정보라 숨긴다 (D-9, D-10).
/// 사진을 누르면 전체 화면 사진 뷰어가 열리고, 뷰어와 같은 사진 위치를 쓴다 (D-27).
/// 높이와 배지 모양은 Figma 상세 시안(2432:8829)을 따른다.
struct PopupHeroImageSection: View {
    let detail: PopupDetail
    let isAdmin: Bool
    /// 상단 바 아래에 버튼을 두려고 받는 화면 위쪽 안전 영역 높이
    let topInset: CGFloat
    let onDeactivate: () -> Void

    /// 대표 이미지와 전체 화면 사진 뷰어가 함께 쓰는 현재 사진 위치
    @State private var selectedIndex = 0
    @State private var isPhotoViewerPresented = false

    static let height: CGFloat = 340
    var body: some View {
        GeometryReader { geo in
            let pull = max(0, geo.frame(in: .global).minY)

            ZStack(alignment: .bottom) {
                TabView(selection: $selectedIndex) {
                    ForEach(Array(detail.imageUrlList.enumerated()), id: \.offset) { index, imageUrl in
                        PopupHeroPhotoButton(
                            imageUrl: imageUrl,
                            size: CGSize(width: geo.size.width, height: Self.height + pull),
                            action: { isPhotoViewerPresented = true }
                        )
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: Self.height + pull)
                .offset(y: -pull)

                HStack(alignment: .bottom) {
                    PopupViewCountBadge(viewCount: detail.viewCount)
                    Spacer()
                    // 사진이 1장 이상이면 "현재 / 전체"를 보여 준다. 1장이어도 "1 / 1"이다.
                    if detail.imageUrlList.isEmpty == false {
                        PopupPhotoNumberBadge(selectedIndex: selectedIndex, count: detail.imageUrlList.count)
                    }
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
        .fullScreenCover(isPresented: $isPhotoViewerPresented) {
            PopupPhotoViewer(imageUrlList: detail.imageUrlList, selectedIndex: $selectedIndex)
        }
    }
}

/// 대표 이미지 사진 한 장. 누르면 전체 화면 사진 뷰어를 연다.
/// 화면 너비를 채우는 사진이라 눌렀을 때 줄어드는 효과를 넣지 않는다.
private struct PopupHeroPhotoButton: View {
    let imageUrl: String
    let size: CGSize
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            KFImage(URL(string: imageUrl))
                .placeholder { PPColor.backgroundSecondary }
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: size.width, height: size.height)
                .clipped()
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("사진 크게 보기", bundle: .module))
    }
}

/// 대표 이미지 왼쪽 아래 조회수 배지 (Figma 2432:8848)
private struct PopupViewCountBadge: View {
    let viewCount: Int

    private static let iconSize: CGFloat = 16

    var body: some View {
        HStack(spacing: PopupDetailLayout.viewCountBadgeSpacing) {
            PopupDetailIconImage(icon: .eye, size: Self.iconSize)
                .accessibilityHidden(true)
            Text("\(viewCount)명이 봤어요", bundle: .module)
                .popupDetailText(.badge)
        }
        .foregroundStyle(PPColor.background)
        .padding(.vertical, PopupDetailLayout.heroBadgeVerticalPadding)
        .padding(.leading, PPSpacing.s12)
        .padding(.trailing, PopupDetailLayout.viewCountBadgeTrailingPadding)
        .background(Capsule().fill(PopupDetailColor.heroBadgeBackground))
    }
}

/// 대표 이미지 오른쪽 아래 "현재 / 전체" 사진 번호 배지. 사진이 1장 이상일 때만 부른다.
private struct PopupPhotoNumberBadge: View {
    let selectedIndex: Int
    let count: Int

    var body: some View {
        let current = min(selectedIndex, count - 1) + 1
        Text(verbatim: "\(current) / \(count)")
            .popupDetailText(.badge)
            .padding(.vertical, PopupDetailLayout.heroBadgeVerticalPadding)
            .padding(.horizontal, PPSpacing.s12)
            .background(Capsule().fill(PopupDetailColor.heroBadgeBackground))
            .accessibilityLabel(Text("사진 \(current) / \(count)", bundle: .module))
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
