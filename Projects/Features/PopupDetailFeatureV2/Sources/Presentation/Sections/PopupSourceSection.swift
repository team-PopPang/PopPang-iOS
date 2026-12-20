import Domain
import DSKit
import SwiftUI

/// "SNS · 홈페이지" 제목과 출처 버튼 하나. 출처를 판별하지 못하면 섹션을 그리지 않는다 (R11, Q1).
struct PopupSourceSection: View {
    let link: PopupSourceLink

    var body: some View {
        HStack {
            Text("SNS · 홈페이지", bundle: .module)
                .popupDetailText(.sectionTitle)
            Spacer()
            PopupSourceButton(link: link)
        }
    }
}

/// 인스타그램은 인스타 아이콘, X는 글자 "X", 그 밖의 웹 주소는 집 모양 홈페이지 아이콘이다.
/// Figma 시안의 지구본 버튼은 쓰지 않는다. 접근성 라벨은 Android와 같다.
struct PopupSourceButton: View {
    @Environment(\.openURL) private var openURL

    let link: PopupSourceLink

    static let size: CGFloat = 48

    var body: some View {
        Button {
            openURL(link.url)
        } label: {
            PopupSourceIcon(link: link)
                .foregroundStyle(PPColor.textPrimary)
                .frame(width: Self.size, height: Self.size)
                .background(
                    RoundedRectangle(cornerRadius: PopupDetailLayout.sourceButtonCornerRadius)
                        .fill(PopupDetailColor.sourceButtonBackground)
                )
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(label)
    }

    private var label: Text {
        switch link {
        case .instagram:
            Text("인스타그램", bundle: .module)
        case .x:
            Text("X에서 보기", bundle: .module)
        case .website:
            Text("홈페이지", bundle: .module)
        }
    }
}

/// 출처 버튼 안 아이콘. 인스타그램은 시안 아이콘, X는 글자 "X", 웹 주소는 DSKit 집 모양 아이콘이다.
private struct PopupSourceIcon: View {
    let link: PopupSourceLink

    private static let iconSize: CGFloat = 20

    var body: some View {
        switch link {
        case .instagram:
            PopupDetailIconImage(icon: .instagram, size: Self.iconSize)
        case .x:
            Text(verbatim: "X")
                .ppTextStyle(.title1, weight: .medium)
        case .website:
            DSKitResource.image("homepage")
                .renderingMode(.template)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: Self.iconSize, height: Self.iconSize)
        }
    }
}

#Preview {
    VStack(spacing: PPSpacing.s20) {
        PopupSourceSection(link: .instagram(URL(string: "https://www.instagram.com/p/abc")!))
        PopupSourceSection(link: .x(URL(string: "https://x.com/i/web/status/1")!))
        PopupSourceSection(link: .website(URL(string: "https://popup.example.com")!))
    }
    .padding()
}
