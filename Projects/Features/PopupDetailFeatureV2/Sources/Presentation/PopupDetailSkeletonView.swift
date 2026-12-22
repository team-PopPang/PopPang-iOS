import DSKit
import SwiftUI

/// 상세 데이터를 받는 동안 보여 주는 자리 (스펙 D-11).
///
/// 불러온 뒤의 배치(사진 340 → 칩 · 이름 → 주소 · 기간 · 운영 시간 → 지도 상자 → 길찾기 버튼 → 구분 띠 → SNS → 아래 바)를
/// 그대로 따라 그려서 내용이 들어올 때 화면이 덜 흔들리게 한다. 실패해서 다시 요청하는 동안에도 이 화면이 이어진다.
/// 여백과 크기는 불러온 화면과 같은 `PopupDetailLayout` 값을 쓴다.
struct PopupDetailSkeletonView: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 0) {
                // 사진 자리. 실제 화면처럼 상단 바 아래까지 깐다.
                Rectangle()
                    .fill(PPColor.divider)
                    .frame(height: PopupHeroImageSection.height)

                VStack(alignment: .leading, spacing: PPSpacing.s12) {
                    PPSkeletonBlock(width: 60, height: 26, radius: PopupDetailLayout.categoryChipCornerRadius)
                    PPSkeletonBlock(width: 240, height: PopupDetailText.title.lineHeight)
                }
                .padding(.horizontal, PopupDetailLayout.horizontalPadding)
                .padding(.vertical, PopupDetailLayout.titleVerticalPadding)

                PopupDetailDivider()

                PopupVisitInfoSkeleton()
                    .padding(.horizontal, PopupDetailLayout.horizontalPadding)
                    .padding(.top, PPSpacing.s12)
                    .padding(.bottom, PopupDetailLayout.visitInfoBottomPadding)

                PopupDetailSectionBand(height: PopupDetailLayout.visitInfoBandHeight)

                HStack {
                    PPSkeletonBlock(width: 133, height: PopupDetailText.sectionTitle.lineHeight)
                    Spacer()
                    PPSkeletonBlock(
                        width: PopupSourceButton.size,
                        height: PopupSourceButton.size,
                        radius: PopupDetailLayout.sourceButtonCornerRadius
                    )
                }
                .padding(.horizontal, PopupDetailLayout.horizontalPadding)
                .padding(.top, PopupDetailLayout.sourceTopPadding)
                .padding(.bottom, PopupDetailLayout.sourceBottomPadding)
            }
            // 화면보다 길면(iPhone SE 등) 실제 화면처럼 위에서부터 보이고 아래는 잘린다.
            // minHeight 0이 있어야 내용 높이보다 작게 줄어든다.
            .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
            .clipped()

            PopupBottomBarSkeleton()
        }
        .ppSkeletonShimmer()
        // 아래 바도 실제 화면처럼 화면 아래 끝에서 잰다.
        .ignoresSafeArea()
        .background(PPColor.background)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("팝업 정보를 불러오는 중", bundle: .module, comment: "VoiceOver label while the popup detail is loading"))
    }
}

/// 방문 정보 자리: 주소 · 기간 · 운영 시간 줄, 지도 상자, 길찾기 버튼
private struct PopupVisitInfoSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: PopupDetailLayout.visitInfoSpacing) {
            // 값 폭은 실제 글자처럼 줄마다 다르게 둔다. 주소는 지번 · 도로명 두 줄이다.
            VStack(alignment: .leading, spacing: PPSpacing.s4) {
                PopupInfoRowSkeleton(width: 220, secondaryWidth: 160)
                PopupInfoRowSkeleton(width: 150)
                PopupInfoRowSkeleton(width: 110)
            }

            PPSkeletonBlock(height: PopupLocationMapView.height, radius: PopupDetailLayout.mapCornerRadius)
            PPSkeletonBlock(height: 46, radius: PopupDetailLayout.mapCornerRadius)
        }
    }
}

/// 방문 정보 한 줄 자리: 아이콘과 값. 둘째 줄이 있으면 실제 주소 줄처럼 높이가 45다.
private struct PopupInfoRowSkeleton: View {
    let width: CGFloat
    var secondaryWidth: CGFloat?

    var body: some View {
        HStack(alignment: secondaryWidth == nil ? .center : .top, spacing: PPSpacing.s10) {
            Circle()
                .fill(PPColor.divider)
                .frame(width: 20, height: 20)
                .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: PPSpacing.s4 / 2) {
                PPSkeletonBlock(width: width, height: 17)
                    .frame(height: PopupDetailText.infoPrimary.lineHeight)
                if let secondaryWidth {
                    PPSkeletonBlock(width: secondaryWidth, height: 14)
                        .frame(height: PopupDetailText.infoSecondary.lineHeight)
                }
            }
        }
    }
}

/// 아래 바 자리: 공유 버튼과 하트
private struct PopupBottomBarSkeleton: View {
    var body: some View {
        HStack(spacing: PPSpacing.s12) {
            PPSkeletonBlock(height: 60, radius: PopupDetailLayout.shareCornerRadius)
            Circle()
                .fill(PPColor.divider)
                .frame(width: 30, height: 30)
        }
        .padding(.top, PopupDetailLayout.bottomBarTopPadding)
        .padding(.bottom, PopupDetailLayout.bottomBarBottomPadding)
        .padding(.horizontal, PopupDetailLayout.horizontalPadding)
        .background(PPColor.background)
        .overlay(alignment: .top) {
            PopupDetailDivider()
        }
    }
}

#Preview {
    PopupDetailSkeletonView()
}
