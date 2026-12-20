import DSKit
import NMapsMap
import SwiftUI
import UIKit

/// 장소 아래 지도 미리보기. 움직이지 않는 네이버 지도에 마커 하나를 줌 15로 보여 준다 (D-5).
/// 마커는 디자인 마커가 나오기 전까지 쓰는 임시 주황 핀이고, 핀 몸통이 지도 한가운데에 오게 맞춘다.
///
/// 이동 · 줌 · 기울기 · 회전 · 멈춤 제스처를 모두 꺼서 상세 화면의 스크롤을 막지 않는다. 눌러도 동작이 없다.
/// 지도 인증은 앱 시작 때 `AppSDKInitializer`가 하고, Demo 앱은 시작할 때 앱과 같은 키를 넣는다.
/// Preview에는 인증 키가 없어 지도가 그려지지 않는다.
struct PopupLocationMapView: UIViewRepresentable {
    let latitude: Double
    let longitude: Double

    static let height: CGFloat = 118
    static let zoom: Double = 15
    /// 임시 핀 크기. 끝(아래 가운데)이 팝업 위치를 가리킨다.
    static let markerSize = CGSize(width: 28, height: 36)

    func makeUIView(context: Context) -> PopupLocationMapContainerView {
        let view = PopupLocationMapContainerView()
        view.show(NMGLatLng(lat: latitude, lng: longitude))
        return view
    }

    func updateUIView(_ view: PopupLocationMapContainerView, context: Context) {
        view.show(NMGLatLng(lat: latitude, lng: longitude))
    }
}

/// 지도와 마커를 담고, 크기가 바뀔 때마다 카메라를 마커 위치로 다시 맞춘다.
///
/// 마커 그림의 기준점(앵커)은 핀 끝이다. 핀 끝을 지도 가운데에 두면 핀 몸통이 위쪽 절반에 떠 보이므로,
/// 카메라를 옮길 때 기준점(pivot)을 핀 높이의 절반만큼 아래로 내려 핀 몸통이 한가운데에 오게 한다.
///
/// SwiftUI는 크기 0으로 뷰를 만든 뒤 나중에 크기를 준다. 크기 0일 때 옮긴 카메라는 크기가 생긴 뒤 가운데가 어긋나서,
/// 마커가 상자 위쪽으로 밀려 잘린다. 그래서 크기가 정해진 뒤에 한 번 더 옮긴다.
final class PopupLocationMapContainerView: UIView {
    private let mapView = NMFMapView(frame: .zero)
    private let marker: NMFMarker = {
        let marker = NMFMarker()
        marker.iconImage = NMFOverlayImage(image: PopupLocationMapContainerView.makeTemporaryMarkerImage())
        return marker
    }()
    private var position: NMGLatLng?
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

    /// 같은 위치면 아무것도 하지 않는다.
    func show(_ newPosition: NMGLatLng) {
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
            update.pivot = CGPoint(x: 0.5, y: 0.5 + PopupLocationMapView.markerSize.height / 2 / bounds.height)
        }
        mapView.moveCamera(update)
    }

    /// 디자인 마커가 나오기 전까지 쓰는 임시 마커. 흰 테두리를 두른 주황 물방울 핀이고 가운데에 흰 점이 있다.
    static func makeTemporaryMarkerImage() -> UIImage {
        let size = PopupLocationMapView.markerSize
        let lineWidth: CGFloat = 2
        let radius = size.width / 2 - lineWidth / 2
        let center = CGPoint(x: size.width / 2, y: lineWidth / 2 + radius)
        let tip = CGPoint(x: size.width / 2, y: size.height - lineWidth / 2)
        // 핀 끝에서 원에 그은 접선이 원과 만나는 각도. 원 중심에서 바로 아래(π/2)를 기준으로 양옆으로 벌어진다.
        let spread = acos(radius / (tip.y - center.y))

        let pin = UIBezierPath()
        pin.move(to: tip)
        pin.addArc(
            withCenter: center,
            radius: radius,
            startAngle: .pi / 2 - spread,
            endAngle: .pi / 2 + spread,
            clockwise: false
        )
        pin.close()
        pin.lineWidth = lineWidth
        pin.lineJoinStyle = .round

        let dotRadius = radius * 0.35
        let dot = UIBezierPath(
            ovalIn: CGRect(x: center.x - dotRadius, y: center.y - dotRadius, width: dotRadius * 2, height: dotRadius * 2)
        )

        return UIGraphicsImageRenderer(size: size).image { _ in
            UIColor(PPColor.brand).setFill()
            pin.fill()
            UIColor(PPColor.background).setStroke()
            pin.stroke()
            UIColor(PPColor.background).setFill()
            dot.fill()
        }
    }
}
