import DSKit
import NMapsMap
import SwiftUI
import UIKit

/// 장소 아래 지도 미리보기. 움직이지 않는 네이버 지도에 마커 하나를 줌 15로 보여 준다 (D-5).
/// 마커는 시안의 가게 동그라미와 이름표(2623:5528)이고, 마커 전체가 지도 한가운데에 오게 맞춘다 (D-28).
///
/// 이동 · 줌 · 기울기 · 회전 · 멈춤 제스처를 모두 꺼서 상세 화면의 스크롤을 막지 않는다. 눌러도 동작이 없다.
/// 지도 인증은 앱 시작 때 `AppSDKInitializer`가 하고, Demo 앱은 시작할 때 앱과 같은 키를 넣는다.
/// Preview에는 인증 키가 없어 지도가 그려지지 않는다.
struct PopupLocationMapView: UIViewRepresentable {
    let latitude: Double
    let longitude: Double
    /// 마커 이름표에 쓰는 팝업 이름
    let name: String

    static let height: CGFloat = 118
    static let zoom: Double = 15

    func makeUIView(context: Context) -> PopupLocationMapContainerView {
        let view = PopupLocationMapContainerView()
        updateUIView(view, context: context)
        return view
    }

    func updateUIView(_ view: PopupLocationMapContainerView, context: Context) {
        view.show(
            latitude: latitude,
            longitude: longitude,
            name: name,
            displayScale: context.environment.displayScale
        )
    }
}

/// 지도와 마커를 담고, 크기가 바뀔 때마다 카메라를 마커 위치로 다시 맞춘다.
///
/// 마커 그림의 기준점(앵커)은 동그라미 가운데다. 동그라미를 지도 가운데에 두면 이름표만큼 아래로 처져 보이므로,
/// 카메라를 옮길 때 기준점(pivot)을 위로 올려 동그라미와 이름표를 합친 마커가 한가운데에 오게 한다.
///
/// SwiftUI는 크기 0으로 뷰를 만든 뒤 나중에 크기를 준다. 크기 0일 때 옮긴 카메라는 크기가 생긴 뒤 가운데가 어긋나서,
/// 마커가 상자 위쪽으로 밀려 잘린다. 그래서 크기가 정해진 뒤에 한 번 더 옮긴다.
final class PopupLocationMapContainerView: UIView {
    private let mapView = NMFMapView(frame: .zero)
    private let marker: NMFMarker = {
        let marker = NMFMarker()
        // 마커 뒤로 지도 자체의 장소 아이콘 · 이름이 비치지 않게 겹치는 기호를 숨긴다.
        marker.isHideCollidedSymbols = true
        return marker
    }()
    private var position: NMGLatLng?
    private var name: String?
    /// 마커 그림을 만든 배율. 화면에 붙기 전에는 정해지지 않았을 수 있어, 바뀌면 그림을 다시 만든다.
    private var displayScale: CGFloat?
    /// 지금 마커에 넣은 그림
    var markerImage: UIImage { marker.iconImage.image }
    private var lastCenteredSize: CGSize = .zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        mapView.isScrollGestureEnabled = false
        mapView.isZoomGestureEnabled = false
        mapView.isTiltGestureEnabled = false
        mapView.isRotateGestureEnabled = false
        mapView.isStopGestureEnabled = false
        mapView.isUserInteractionEnabled = false
        addSubview(mapView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        mapView.frame = bounds
        guard bounds.width > 0, bounds.height > 0, bounds.size != lastCenteredSize else { return }
        lastCenteredSize = bounds.size
        // 지도가 새 크기로 화면을 다시 잡은 뒤에 옮겨야 가운데가 맞는다.
        mapView.layoutIfNeeded()
        moveCamera()
    }

    /// 이름이나 화면 배율이 바뀌면 마커 그림을 다시 만들고, 같은 위치면 카메라를 옮기지 않는다.
    func show(latitude: Double, longitude: Double, name newName: String, displayScale newScale: CGFloat) {
        if name != newName || displayScale != newScale {
            name = newName
            displayScale = newScale
            updateMarkerImage(name: newName, displayScale: newScale)
        }
        let newPosition = NMGLatLng(lat: latitude, lng: longitude)
        if let position, position.lat == newPosition.lat, position.lng == newPosition.lng { return }
        position = newPosition
        // 위치를 먼저 정한 뒤 지도에 붙인다. 위치가 없는 마커는 지도에 붙여도 그려지지 않는다.
        marker.position = newPosition
        if marker.mapView == nil {
            marker.mapView = mapView
        }
        moveCamera()
    }

    private func moveCamera() {
        guard let position else { return }
        let update = NMFCameraUpdate(scrollTo: position, zoomTo: PopupLocationMapView.zoom)
        // 크기가 0이면 기본 기준점(가운데)으로 옮기고, 크기가 정해진 뒤 `layoutSubviews`에서 다시 맞춘다.
        if bounds.height > 0 {
            update.pivot = CGPoint(x: 0.5, y: 0.5 - PopupMapMarkerView.ringCenterOffset / bounds.height)
        }
        mapView.moveCamera(update)
    }

    private func updateMarkerImage(name: String, displayScale: CGFloat) {
        guard let image = PopupMapMarkerView.makeImage(name: name, scale: displayScale) else { return }
        marker.iconImage = NMFOverlayImage(image: image)
        marker.anchor = PopupMapMarkerView.anchor(imageHeight: image.size.height)
    }
}

/// 지도 마커. 빨간 테두리 동그라미 안에 가게 아이콘이 있고, 아래에 팝업 이름표가 붙는다 (Figma 2623:5528).
/// 네이버 지도 마커는 그림만 받으므로 이 뷰를 그림으로 바꿔 넣는다(`makeImage`).
struct PopupMapMarkerView: View {
    let name: String

    /// 그림자가 그림 가장자리에서 잘리지 않게 두르는 여백
    private static let shadowInset: CGFloat = 10

    /// 마커 전체 가운데에서 동그라미 가운데까지의 거리. 동그라미가 이만큼 위에 있다.
    static var ringCenterOffset: CGFloat {
        let labelHeight = PopupDetailText.markerName.lineHeight + PopupDetailLayout.markerLabelVerticalPadding * 2
        return (PPSpacing.s4 + labelHeight) / 2
    }

    var body: some View {
        VStack(spacing: PPSpacing.s4) {
            PopupMapMarkerRing()
            PopupMapMarkerLabel(name: name)
        }
        .padding(Self.shadowInset)
    }

    /// 마커 그림. 이름표가 최대 너비를 넘으면 이름을 "…"로 줄인다.
    @MainActor
    static func makeImage(name: String, scale: CGFloat) -> UIImage? {
        let renderer = ImageRenderer(content: PopupMapMarkerView(name: name))
        renderer.scale = max(scale, 1)
        renderer.proposedSize = ProposedViewSize(
            width: PopupDetailLayout.markerLabelMaxWidth + shadowInset * 2,
            height: nil
        )
        return renderer.uiImage
    }

    /// 마커 그림에서 팝업 위치를 가리키는 점. 동그라미 가운데다.
    static func anchor(imageHeight: CGFloat) -> CGPoint {
        CGPoint(x: 0.5, y: (shadowInset + PopupDetailLayout.markerRingSize / 2) / imageHeight)
    }
}

/// 마커 위쪽 동그라미 (Figma 2623:5529). 그림자는 바탕 원에만 준다.
private struct PopupMapMarkerRing: View {
    var body: some View {
        PopupDetailIconImage(icon: .store, size: PopupDetailLayout.markerIconSize)
            .foregroundStyle(PopupDetailColor.markerIcon)
            .frame(width: PopupDetailLayout.markerRingSize, height: PopupDetailLayout.markerRingSize)
            .background(
                Circle()
                    .fill(PopupDetailColor.markerThumb)
                    .applyShadow(color: PPColor.textStrong, alpha: 0.18, x: 0, y: 2, blur: 8)
            )
            .overlay(
                Circle()
                    .strokeBorder(PopupDetailColor.markerRing, lineWidth: PopupDetailLayout.markerRingBorderWidth)
            )
    }
}

/// 마커 아래 흰 이름표 (Figma 2623:5535)
private struct PopupMapMarkerLabel: View {
    let name: String

    var body: some View {
        Text(name)
            .popupDetailText(.markerName)
            .lineLimit(1)
            .padding(.vertical, PopupDetailLayout.markerLabelVerticalPadding)
            .padding(.horizontal, PPSpacing.s8)
            .background(
                RoundedRectangle(cornerRadius: PopupDetailLayout.markerLabelCornerRadius)
                    .fill(PPColor.background)
                    .applyShadow(color: PPColor.textStrong, alpha: 0.12, x: 0, y: 1, blur: 4)
            )
    }
}

#Preview {
    VStack {
        PopupMapMarkerView(name: "모락절미")
        PopupMapMarkerView(name: "스위트스팟 SPIN-OFF 26 10월 세션")
    }
    .padding()
    .background(PPColor.divider)
}
