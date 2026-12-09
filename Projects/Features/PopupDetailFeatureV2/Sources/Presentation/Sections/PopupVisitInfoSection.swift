import Domain
import DSKit
import SwiftUI
import UIKit

/// 이름 위 카테고리 칩과 팝업 이름
struct PopupTitleSection: View {
    let detail: PopupDetail

    var body: some View {
        VStack(alignment: .leading, spacing: PPSpacing.s12) {
            // 디자인과 카드처럼 첫 카테고리 하나만 보여 준다 (Q4).
            if let category = detail.recommendList.first {
                PopupDetailCategoryChip(text: category)
            }

            // 두 줄일 때도 줄 높이가 시안(36)과 같도록 UILabel로 그린다 (D-23).
            PopupDetailLabel(text: detail.name, style: .title, lineLimit: 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 이름 위 주황 카테고리 칩. 시안(2432:8857) 값이라 다른 화면이 쓰는 DSKit `PopupCategoryTag`와 따로 둔다 (D-22).
private struct PopupDetailCategoryChip: View {
    let text: String

    var body: some View {
        Text(text)
            .popupDetailText(.categoryChip)
            .lineLimit(1)
            .padding(.vertical, PPSpacing.s5)
            .padding(.horizontal, PPSpacing.s10)
            .background(
                RoundedRectangle(cornerRadius: PopupDetailLayout.categoryChipCornerRadius)
                    .fill(PopupDetailColor.categoryChipBackground)
            )
    }
}

/// 방문 정보: 주소 줄과 복사, 기간, 운영 시간, 지도 미리보기, 길찾기 버튼
struct PopupVisitInfoSection: View {
    @Environment(\.openURL) private var openURL

    let detail: PopupDetail
    /// 주소를 복사했을 때. 화면이 "복사되었습니다."를 보여 준다.
    let onCopyAddress: () -> Void

    /// "운영 중" 배지를 그릴지. 판정이 기간과 시작 · 종료 시각만 봐서 휴무일 · 브레이크타임에도 배지가 뜨므로 지금은 숨긴다 (D-24).
    /// 판정 규칙(`PopupOpenStatus`)과 배지 모양은 남겨 두어, 휴무 정보를 받으면 이 값만 바꿔 다시 켠다.
    static let showsOpenBadge = false

    /// 정보 줄 아이콘 크기와, 아이콘을 담는 칸 크기. 칸이 줄 높이(36)를 정한다 (Figma 2432:8861).
    private static let iconSize: CGFloat = 20
    private static let iconBoxSize: CGFloat = 36
    private static let copyIconSize: CGFloat = 16
    private static let copyButtonSize: CGFloat = 34
    private static let directionsIconSize: CGFloat = 18
    private static let directionsHeight: CGFloat = 46

    var body: some View {
        VStack(alignment: .leading, spacing: PopupDetailLayout.visitInfoSpacing) {
            VStack(alignment: .leading, spacing: PPSpacing.s4) {
                addressRow
                periodRow
                openingHoursRow
            }
            mapPreview
            directionsButton
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 주소

    /// 응답에 장소명이 없어 지번 주소를 첫 줄에, 도로명이 다르면 둘째 줄에 회색으로 보여 준다 (Q3). 복사는 도로명이다.
    @ViewBuilder
    private var addressRow: some View {
        let lines = Self.addressLines(address: detail.address, roadAddress: detail.roadAddress)
        if let primary = lines.primary {
            HStack(alignment: .top, spacing: PPSpacing.s10) {
                infoIcon(.pin, label: Text("운영 장소", bundle: .module))

                VStack(alignment: .leading, spacing: PPSpacing.s4 / 2) {
                    Text(primary)
                        .popupDetailText(.infoPrimary)
                    if let secondary = lines.secondary {
                        Text(secondary)
                            .popupDetailText(.infoSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    UIPasteboard.general.string = detail.roadAddress
                    onCopyAddress()
                } label: {
                    PopupDetailIcon.copy.image(size: Self.copyIconSize)
                        .foregroundStyle(PPColor.textPrimary)
                        .frame(width: Self.copyButtonSize, height: Self.copyButtonSize)
                        .overlay(
                            RoundedRectangle(cornerRadius: PPRadius.medium)
                                .strokeBorder(PopupDetailColor.buttonBorder, lineWidth: 1)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel(Text("주소 복사", bundle: .module))
            }
        }
    }

    /// 지번(없으면 도로명)이 첫 줄, 도로명이 첫 줄과 다르면 둘째 줄이다. 둘 다 비면 줄이 없다.
    static func addressLines(address: String, roadAddress: String) -> (primary: String?, secondary: String?) {
        let address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let road = roadAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        let primary = address.isEmpty ? road : address
        guard primary.isEmpty == false else { return (nil, nil) }
        return (primary, road.isEmpty || road == primary ? nil : road)
    }

    // MARK: - 기간 · 운영 시간

    private var periodRow: some View {
        HStack(spacing: PPSpacing.s10) {
            infoIcon(.calendar, label: Text("운영 날짜", bundle: .module))
            Text(PopupDetailFormat.period(start: detail.startDate, end: detail.endDate))
                .popupDetailText(.infoPrimary)
        }
    }

    /// 시작 · 종료 시각이 둘 다 있을 때만 그린다. 배지를 켜면 줄 오른쪽 끝에 두고, 서울 시각으로 매 분 다시 판정한다 (D-4, D-24).
    @ViewBuilder
    private var openingHoursRow: some View {
        if let hours = PopupDetailFormat.openingHours(open: detail.openTime, close: detail.closeTime) {
            HStack(spacing: PPSpacing.s10) {
                infoIcon(.clock, label: Text("운영 시간", bundle: .module))
                Text(verbatim: hours)
                    .popupDetailText(.infoPrimary)

                Spacer(minLength: 0)

                if Self.showsOpenBadge {
                    TimelineView(.everyMinute) { context in
                        if PopupOpenStatus.isOpen(
                            startDate: detail.startDate,
                            endDate: detail.endDate,
                            openTime: detail.openTime,
                            closeTime: detail.closeTime,
                            now: context.date
                        ) {
                            PopupOpenBadge()
                        }
                    }
                }
            }
        }
    }

    // MARK: - 지도 · 길찾기

    @ViewBuilder
    private var mapPreview: some View {
        if let latitude = detail.latitude, let longitude = detail.longitude,
           NaverMapLink.isValidDestination(latitude: latitude, longitude: longitude) {
            PopupLocationMapView(latitude: latitude, longitude: longitude)
                .frame(height: PopupLocationMapView.height)
                .clipShape(RoundedRectangle(cornerRadius: PopupDetailLayout.mapCornerRadius))
                .accessibilityHidden(true)
        }
    }

    /// 좌표가 유효하면 길찾기, 아니면 주소 검색이다. 둘 다 못 만들면 버튼이 없다 (D-6).
    @ViewBuilder
    private var directionsButton: some View {
        if let link = NaverMapLink.make(
            latitude: detail.latitude,
            longitude: detail.longitude,
            name: detail.name,
            address: detail.roadAddress,
            appName: Bundle.main.bundleIdentifier ?? ""
        ) {
            Button {
                openNaverMap(link)
            } label: {
                HStack(spacing: PopupDetailLayout.directionsSpacing) {
                    PopupDetailIcon.navigation.image(size: Self.directionsIconSize)
                        .accessibilityHidden(true)
                    Group {
                        switch link {
                        case .route:
                            Text("지도 앱으로 길찾기", bundle: .module)
                        case .search:
                            Text("지도 앱에서 주소 검색", bundle: .module)
                        }
                    }
                    .popupDetailText(.directions)
                }
                .foregroundStyle(PPColor.textPrimary)
                .frame(maxWidth: .infinity, minHeight: Self.directionsHeight)
                .overlay(
                    RoundedRectangle(cornerRadius: PopupDetailLayout.mapCornerRadius)
                        .strokeBorder(PopupDetailColor.buttonBorder, lineWidth: 1)
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
        }
    }

    /// 네이버지도가 깔려 있으면 길찾기를, 없으면 App Store 네이버지도 페이지를 연다.
    /// 설치 확인은 앱 Info.plist의 `LSApplicationQueriesSchemes`에 `nmap`이 있어야 동작한다 (Q6).
    private func openNaverMap(_ link: NaverMapLink) {
        guard let schemeURL = URL(string: "\(NaverMapLink.scheme)://"),
              UIApplication.shared.canOpenURL(schemeURL)
        else {
            openURL(NaverMapLink.appStoreURL)
            return
        }
        openURL(link.url)
    }

    /// 진한 주황 선 아이콘(시안 색). 칸(36) 가운데에 두어 글자 첫 줄과 높이를 맞춘다.
    private func infoIcon(_ icon: PopupDetailIcon, label: Text) -> some View {
        icon.image(size: Self.iconSize)
            .foregroundStyle(PPColor.brandStrong)
            .frame(width: Self.iconBoxSize, height: Self.iconBoxSize)
            .accessibilityLabel(label)
    }
}

/// 초록 "운영 중" 배지
struct PopupOpenBadge: View {
    var body: some View {
        Text("운영 중", bundle: .module)
            .popupDetailText(.openBadge)
            .padding(.vertical, PPSpacing.s4 / 2)
            .padding(.horizontal, PopupDetailLayout.openBadgeHorizontalPadding)
            .background(
                RoundedRectangle(cornerRadius: PopupDetailLayout.openBadgeCornerRadius)
                    .fill(PPColor.successSubtle)
            )
    }
}

#Preview {
    ScrollView {
        VStack(alignment: .leading, spacing: PPSpacing.s20) {
            PopupOpenBadge()
            Text(verbatim: "\(PopupVisitInfoSection.addressLines(address: "서울 성동구 성수동2가 273-2", roadAddress: "서울 성동구 뚝섬로13길 5"))")
        }
        .padding()
    }
}
