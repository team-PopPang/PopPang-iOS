import DSKit
import SwiftUI

/// 팝업 사진을 원본 비율 그대로 전체 화면에 보여 준다. 기존 상세 모듈(#166)의 뷰어를 V2로 옮겼다 (D-27).
///
/// 상세 화면 사진은 대표 이미지 높이에 맞춰 잘려 보인다. 세로로 긴 포스터도 위아래가 잘리지 않게
/// 화면 안에 맞춰(`.fit`) 그리고, 좌우로 넘겨 다른 사진을 본다. 포스터의 작은 글자를 읽을 수 있게
/// 두 손가락으로 벌리거나 두 번 탭해 확대한다(`ZoomableRemoteImage`).
/// `selectedIndex`는 대표 이미지와 같은 값이라, 닫으면 마지막에 본 사진이 상세 화면에 남는다.
struct PopupPhotoViewer: View {
    @Environment(\.dismiss) private var dismiss

    let imageUrlList: [String]
    @Binding var selectedIndex: Int

    var body: some View {
        ZStack(alignment: .top) {
            Color.black
                .ignoresSafeArea()

            TabView(selection: $selectedIndex) {
                ForEach(Array(imageUrlList.enumerated()), id: \.offset) { index, imageUrl in
                    ZoomableRemoteImage(
                        url: URL(string: imageUrl),
                        isActive: index == selectedIndex
                    )
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()

            PopupPhotoViewerTopBar(
                selectedIndex: selectedIndex,
                count: imageUrlList.count,
                onClose: { dismiss() }
            )
        }
        .statusBarHidden(true)
    }
}

/// 뷰어 위쪽의 닫기 버튼과 "현재 / 전체" 번호. 사진이 2장 이상일 때만 번호를 보여 준다.
private struct PopupPhotoViewerTopBar: View {
    let selectedIndex: Int
    let count: Int
    let onClose: () -> Void

    private static let height: CGFloat = 44

    var body: some View {
        HStack {
            PopupPhotoViewerCloseButton(action: onClose)

            Spacer()

            if count > 1 {
                Text(verbatim: "\(selectedIndex + 1) / \(count)")
                    .ppTextStyle(.body2)
                    .foregroundStyle(.white)
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, PPSpacing.s10)
        .frame(height: Self.height)
        // 밝은 사진 위에서도 닫기 버튼과 쪽 번호가 보이게 위쪽을 어둡게 깐다.
        .background(alignment: .top) {
            LinearGradient(
                colors: [Color.black.opacity(0.5), Color.black.opacity(0)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)
            .allowsHitTesting(false)
        }
    }
}

/// 흰 X 닫기 버튼 (44)
private struct PopupPhotoViewerCloseButton: View {
    let action: () -> Void

    private static let size: CGFloat = 44

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: Self.size, height: Self.size)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(Text("닫기", bundle: .module))
    }
}
