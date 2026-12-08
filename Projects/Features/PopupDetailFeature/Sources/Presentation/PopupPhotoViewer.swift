import DSKit
import SwiftUI

/// 팝업 사진을 원본 비율 그대로 전체 화면에 보여 준다.
///
/// 상세 화면 사진은 450pt 높이에 맞춰 잘려 보인다. 세로로 긴 포스터도 위아래가 잘리지 않게
/// 화면 안에 맞춰(`.fit`) 그리고, 좌우로 넘겨 다른 사진을 본다. 포스터의 작은 글자를 읽을 수 있게
/// 두 손가락으로 벌리거나 두 번 탭해 확대한다(`ZoomableRemoteImage`).
/// `selectedIndex`는 상세 화면 사진 슬라이더와 같은 값이라, 닫으면 마지막에 본 사진이 상세 화면에 남는다.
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

            topBar
        }
        .statusBarHidden(true)
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel(Text("닫기", bundle: .module))

            Spacer()

            if imageUrlList.count > 1 {
                Text(verbatim: "\(selectedIndex + 1) / \(imageUrlList.count)")
                    .ppTextStyle(.body2)
                    .foregroundStyle(.white)
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, PPSpacing.s10)
        .frame(height: 44)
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
