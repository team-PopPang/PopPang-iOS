import Kingfisher
import SwiftUI
import UIKit

/// 사진을 화면 안에 맞춰 보여 주고, 두 손가락으로 벌리거나 두 번 탭해 확대한다.
///
/// SwiftUI 확대·끌기 제스처는 사진 뷰어의 좌우 넘기기(`TabView`)와 충돌해서 `UIScrollView`의 확대를 쓴다.
/// 확대하지 않았을 때는 내용이 화면보다 크지 않아 좌우로 밀면 `TabView`가 다음 사진으로 넘긴다.
/// 확대한 상태에서는 사진 안을 끌어 볼 수 있고, 다른 사진으로 넘어가면(`isActive == false`) 원래 크기로 돌아간다.
struct ZoomableRemoteImage: UIViewRepresentable {
    let url: URL?
    /// 지금 보고 있는 사진인지. 다른 사진으로 넘기면 확대를 푼다.
    let isActive: Bool

    func makeUIView(context: Context) -> ZoomableImageScrollView {
        ZoomableImageScrollView()
    }

    func updateUIView(_ view: ZoomableImageScrollView, context: Context) {
        view.setImage(url: url)
        if isActive == false {
            view.resetZoom(animated: false)
        }
    }
}

final class ZoomableImageScrollView: UIScrollView, UIScrollViewDelegate {
    /// 두 번 탭했을 때 확대하는 배율
    private static let doubleTapZoomScale: CGFloat = 2.5

    private let imageView = UIImageView()
    private let loadingIndicator = UIActivityIndicatorView(style: .medium)
    private var currentURL: URL?
    /// 확대하지 않은 상태의 배치를 다시 계산할지 판단하려고 마지막 크기를 기억한다.
    private var lastLayoutSize: CGSize = .zero

    init() {
        super.init(frame: .zero)
        delegate = self
        minimumZoomScale = 1
        maximumZoomScale = 4
        bouncesZoom = true
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
        decelerationRate = .fast
        backgroundColor = .clear

        imageView.contentMode = .scaleAspectFit
        imageView.isAccessibilityElement = true
        imageView.accessibilityTraits = .image
        addSubview(imageView)

        loadingIndicator.color = .white
        loadingIndicator.hidesWhenStopped = true
        addSubview(loadingIndicator)

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        addGestureRecognizer(doubleTap)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setImage(url: URL?) {
        guard url != currentURL else { return }
        currentURL = url
        resetZoom(animated: false)
        loadingIndicator.startAnimating()
        imageView.kf.setImage(with: url) { [weak self] _ in
            guard let self else { return }
            loadingIndicator.stopAnimating()
            layoutImageForCurrentSize(force: true)
        }
    }

    func resetZoom(animated: Bool) {
        guard zoomScale != minimumZoomScale else { return }
        setZoomScale(minimumZoomScale, animated: animated)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        loadingIndicator.center = CGPoint(x: contentOffset.x + bounds.width / 2, y: contentOffset.y + bounds.height / 2)
        layoutImageForCurrentSize(force: false)
    }

    // MARK: - UIScrollViewDelegate

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        imageView
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        centerImage()
    }

    // MARK: - Private

    /// 확대하지 않은 상태에서 사진을 화면 안에 맞춘 크기로 놓는다.
    /// 화면 크기가 바뀌었거나 사진을 새로 받았을 때만 다시 계산한다. 확대 중에는 건드리지 않는다.
    private func layoutImageForCurrentSize(force: Bool) {
        guard bounds.size != .zero else { return }
        guard force || bounds.size != lastLayoutSize else { return }
        lastLayoutSize = bounds.size

        let previousZoomScale = zoomScale
        zoomScale = minimumZoomScale
        let fittedSize = fittedImageSize()
        imageView.frame = CGRect(origin: .zero, size: fittedSize)
        contentSize = fittedSize
        if previousZoomScale != minimumZoomScale {
            zoomScale = previousZoomScale
        }
        centerImage()
    }

    private func fittedImageSize() -> CGSize {
        guard let imageSize = imageView.image?.size, imageSize.width > 0, imageSize.height > 0 else {
            return bounds.size
        }
        let scale = min(bounds.width / imageSize.width, bounds.height / imageSize.height)
        return CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
    }

    /// 사진이 화면보다 작은 방향은 가운데에 오도록 여백을 준다.
    private func centerImage() {
        let horizontal = max(0, (bounds.width - contentSize.width) / 2)
        let vertical = max(0, (bounds.height - contentSize.height) / 2)
        contentInset = UIEdgeInsets(top: vertical, left: horizontal, bottom: vertical, right: horizontal)
    }

    @objc private func handleDoubleTap(_ recognizer: UITapGestureRecognizer) {
        if zoomScale > minimumZoomScale {
            setZoomScale(minimumZoomScale, animated: true)
            return
        }

        let point = recognizer.location(in: imageView)
        let scale = min(Self.doubleTapZoomScale, maximumZoomScale)
        let size = CGSize(width: bounds.width / scale, height: bounds.height / scale)
        let rect = CGRect(
            x: point.x - size.width / 2,
            y: point.y - size.height / 2,
            width: size.width,
            height: size.height
        )
        zoom(to: rect, animated: true)
    }
}
