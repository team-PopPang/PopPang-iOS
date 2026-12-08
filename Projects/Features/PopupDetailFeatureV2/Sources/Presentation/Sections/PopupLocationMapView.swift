import NMapsMap
import SwiftUI

/// 장소 아래 지도 미리보기. 움직이지 않는 네이버 지도에 마커 하나를 줌 15로 보여 준다 (D-5).
///
/// 이동 · 줌 · 기울기 · 회전 · 멈춤 제스처를 모두 꺼서 상세 화면의 스크롤을 막지 않는다. 눌러도 동작이 없다.
/// 지도 인증은 앱 시작 때 `AppSDKInitializer`가 한다. Demo 앱과 Preview에는 인증 키가 없어 지도가 그려지지 않을 수 있다.
struct PopupLocationMapView: UIViewRepresentable {
    let latitude: Double
    let longitude: Double

    static let height: CGFloat = 118
    static let zoom: Double = 15

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> NMFMapView {
        let mapView = NMFMapView(frame: .zero)
        mapView.isScrollGestureEnabled = false
        mapView.isZoomGestureEnabled = false
        mapView.isTiltGestureEnabled = false
        mapView.isRotateGestureEnabled = false
        mapView.isStopGestureEnabled = false
        mapView.isUserInteractionEnabled = false

        let marker = NMFMarker()
        marker.mapView = mapView
        context.coordinator.marker = marker
        move(mapView, marker: marker)
        return mapView
    }

    func updateUIView(_ mapView: NMFMapView, context: Context) {
        guard let marker = context.coordinator.marker else { return }
        let position = NMGLatLng(lat: latitude, lng: longitude)
        guard marker.position.lat != position.lat || marker.position.lng != position.lng else { return }
        move(mapView, marker: marker)
    }

    private func move(_ mapView: NMFMapView, marker: NMFMarker) {
        let position = NMGLatLng(lat: latitude, lng: longitude)
        marker.position = position
        mapView.moveCamera(NMFCameraUpdate(scrollTo: position, zoomTo: Self.zoom))
    }

    final class Coordinator {
        var marker: NMFMarker?
    }
}
