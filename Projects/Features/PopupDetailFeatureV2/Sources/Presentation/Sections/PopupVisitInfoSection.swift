import Domain
import DSKit
import SwiftUI
import UIKit

/// 이름 위 카테고리 칩과 팝업 이름
struct PopupTitleSection: View {
    let detail: PopupDetail

    var body: some View {
        VStack(alignment: .leading, spacing: PPSpacing.s8) {
            // 디자인과 카드처럼 첫 카테고리 하나만 보여 준다 (Q4).
            if let category = detail.recommendList.first {
                PopupCategoryTag(text: category)
            }

            Text(detail.name)
                .ppTextStyle(.title2)
                .foregroundStyle(PPColor.textPrimary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 방문 정보: 주소 줄과 복사, 기간, 운영 시간과 "운영 중" 배지, 지도 미리보기, 길찾기 버튼
struct PopupVisitInfoSection: View {
    @Environment(\.openURL) private var openURL

    let detail: PopupDetail
    /// 주소를 복사했을 때. 화면이 "복사되었습니다."를 보여 준다.
    let onCopyAddress: () -> Void

    private static let iconSize: CGFloat = 18

    var body: some View {
        VStack(alignment: .leading, spacing: PPSpacing.s12) {
            addressRow
            periodRow
            openingHoursRow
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
                infoIcon("mappin.and.ellipse", label: Text("운영 장소", bundle: .module))

                VStack(alignment: .leading, spacing: PPSpacing.s4) {
                    Text(primary)
                        .ppTextStyle(.body1, weight: .regular)
                        .foregroundStyle(PPColor.textPrimary)
                    if let secondary = lines.secondary {
                        Text(secondary)
                            .ppTextStyle(.body3)
                            .foregroundStyle(PPColor.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    UIPasteboard.general.string = detail.roadAddress
                    onCopyAddress()
                } label: {
                    DSKitResource.image("copy")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .foregroundStyle(PPColor.textTertiary)
                        .frame(width: Self.iconSize, height: Self.iconSize)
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
            infoIcon("calendar", label: Text("운영 날짜", bundle: .module))
            Text(PopupDetailFormat.period(start: detail.startDate, end: detail.endDate))
                .ppTextStyle(.body1, weight: .regular)
                .foregroundStyle(PPColor.textPrimary)
        }
    }

    /// 시작 · 종료 시각이 둘 다 있을 때만 그린다. 배지는 서울 시각으로 매 분 다시 판정한다 (D-4).
    @ViewBuilder
    private var openingHoursRow: some View {
        if let hours = PopupDetailFormat.openingHours(open: detail.openTime, close: detail.closeTime) {
            HStack(spacing: PPSpacing.s10) {
                infoIcon("clock", label: Text("운영 시간", bundle: .module))
                Text(verbatim: hours)
                    .ppTextStyle(.body1, weight: .regular)
                    .foregroundStyle(PPColor.textPrimary)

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

                Spacer(minLength: 0)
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
                .clipShape(RoundedRectangle(cornerRadius: PPRadius.medium))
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
                HStack(spacing: PPSpacing.s5) {
                    Image(systemName: "location")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: Self.iconSize, height: Self.iconSize)
                    Group {
                        switch link {
                        case .route:
                            Text("지도 앱으로 길찾기", bundle: .module)
                        case .search:
                            Text("지도 앱에서 주소 검색", bundle: .module)
                        }
                    }
                    .ppTextStyle(.body1, weight: .bold)
                }
                .foregroundStyle(PPColor.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 46)
                .overlay(
                    RoundedRectangle(cornerRadius: PPRadius.medium)
                        .stroke(PPColor.border, lineWidth: 1)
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

    private func infoIcon(_ systemName: String, label: Text) -> some View {
        Image(systemName: systemName)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: Self.iconSize, height: Self.iconSize)
            .foregroundStyle(PPColor.brand)
            .accessibilityLabel(label)
    }
}

/// 초록 "운영 중" 배지
struct PopupOpenBadge: View {
    var body: some View {
        Text("운영 중", bundle: .module)
            .ppTextStyle(.caption1, weight: .bold)
            .foregroundStyle(PPColor.success)
            .padding(.vertical, PPSpacing.s4 / 2)
            .padding(.horizontal, PPSpacing.s5)
            .background(
                RoundedRectangle(cornerRadius: PPRadius.small)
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
