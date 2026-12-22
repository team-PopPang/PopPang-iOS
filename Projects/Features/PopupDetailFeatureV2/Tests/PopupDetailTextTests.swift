import CoreText
import SwiftUI
import Testing
import UIKit
@testable import PopupDetailFeatureV2

/// 상세 화면 글자 역할이 Figma 시안처럼 그려지는지 본다 (D-20, D-21, D-23).
/// 값 표를 다시 적지 않고, 글꼴이 실제로 불러와지는지와 화면에 그린 높이 · 굵기를 확인한다.
@MainActor
struct PopupDetailTextTests {
    /// 굵기 축 태그 'wght'
    private static let weightAxis = NSNumber(value: 0x7767_6874)

    private static func weightAxisValue(of font: UIFont) -> Double? {
        let variation = CTFontCopyVariation(font as CTFont) as? [NSNumber: NSNumber]
        return variation?[weightAxis]?.doubleValue
    }

    /// SwiftUI가 잡는 글상자 크기
    private static func size(of view: some View, width: CGFloat = 300) -> CGSize {
        UIHostingController(rootView: view.fixedSize(horizontal: false, vertical: true))
            .sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
    }

    /// 그린 그림의 잉크 양(알파 합). 글자 색과 상관없이 굵을수록 크다.
    private static func inkAmount(of view: some View) -> Int {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        guard let image = renderer.cgImage else { return 0 }

        let width = image.width
        let height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return 0 }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        return stride(from: 3, to: pixels.count, by: 4).reduce(0) { $0 + Int(pixels[$1]) }
    }

    @Test(arguments: PopupDetailText.allCases)
    func 모든_역할이_Noto_Sans_KR의_시안_굵기로_불러와진다(text: PopupDetailText) {
        let font = text.font

        #expect(font.familyName == "Noto Sans KR")
        #expect(font.pointSize == text.size)
        #expect(Self.weightAxisValue(of: font) == Double(text.weight.weightAxisValue))
    }

    @Test
    func Noto_Sans_KR에_없는_일본_한자는_다른_글꼴로_채운다() {
        let font = PopupDetailText.openBadge.font as CTFont
        let string = "営業中" as CFString
        let fallback = CTFontCreateForString(font, string, CFRange(location: 0, length: 1))

        let fallbackFamily = CTFontCopyFamilyName(fallback) as String
        #expect(fallbackFamily != "Noto Sans KR")
        #expect(fallbackFamily != ".LastResort")

        var character = UniChar(("営" as NSString).character(at: 0))
        var glyph = CGGlyph(0)
        #expect(CTFontGetGlyphsForCharacters(fallback, &character, &glyph, 1))
    }

    @Test(arguments: [PopupDetailText.badge, .sectionTitle, .sectionTitleLarge, .infoPrimary, .body, .cardChip, .openBadge, .markerName])
    func 한_줄_글상자_높이가_시안_행간과_같다(text: PopupDetailText) {
        let height = Self.size(of: Text(verbatim: "팝업 1").popupDetailText(text)).height

        #expect(abs(height - text.lineHeight) < 0.5, "\(text): \(height)")
    }

    /// 팝업 이름은 `PopupDetailLabel`(UILabel)로 그려서 줄 수와 상관없이 한 줄이 시안 행간(36)이다 (D-23).
    /// SwiftUI `Text`는 음수 줄 간격을 무시해 두 줄이면 74pt가 된다.
    @Test(arguments: [
        ("스위트스팟 SPIN-OFF 26", 1),
        ("스위트스팟 SPIN-OFF 26\n10월 세션", 2),
        ("스위트스팟 SPIN-OFF 26 10월 세션 공간이 브랜드와 오프라인 경험을 만드는 방법", 2), // 넘치면 두 줄에서 자른다
    ])
    func 팝업_이름은_줄마다_시안_행간이다(name: String, lines: Int) {
        let height = Self.size(of: PopupDetailLabel(text: name, style: .title, lineLimit: 2), width: 350).height

        #expect(abs(height - PopupDetailText.title.lineHeight * CGFloat(lines)) < 0.5, "\(name): \(height)")
    }

    /// UILabel로 그린 이름이 SwiftUI 글자(`popupDetailText`)와 같은 높이에 그려지는지 본다.
    /// 둘 다 시안처럼 줄 위아래를 반씩 깎아야 같다.
    @Test
    func 팝업_이름_글자_높이가_SwiftUI_글자와_같다() throws {
        let name = "스위트스팟 SPIN-OFF"
        let swiftUIInk = try #require(Self.inkRows(of: Text(verbatim: name).popupDetailText(.title)))

        let label = UILabel()
        label.attributedText = PopupDetailText.title.attributedString(name)
        label.numberOfLines = 2
        label.frame = CGRect(origin: .zero, size: label.sizeThatFits(CGSize(width: 350, height: 1000)))
        let labelInk = try #require(Self.inkRows(of: label))

        #expect(abs(labelInk.top - swiftUIInk.top) <= 0.5, "UILabel \(labelInk) vs SwiftUI \(swiftUIInk)")
        #expect(abs(labelInk.bottom - swiftUIInk.bottom) <= 0.5, "UILabel \(labelInk) vs SwiftUI \(swiftUIInk)")
    }

    /// 시안 행간이 "auto"인 글자만 크기의 약 5.6%만큼 위로 옮기고, 고정 행간 글자는 그대로 둔다 (D-25).
    @Test(arguments: PopupDetailText.allCases)
    func auto_행간_글자만_시안_높이로_옮긴다(text: PopupDetailText) {
        if text.usesAutoLineHeight {
            #expect(abs(text.glyphOffset + text.size * 0.056) < 0.01, "\(text): \(text.glyphOffset)")
        } else {
            #expect(text.glyphOffset == 0, "\(text): \(text.glyphOffset)")
        }
    }

    /// "팝업 소개"(20pt, auto 행간)가 글상자 24pt 안에서 시안과 같은 높이에 그려지는지 본다.
    /// 시안(2432:8899)을 재면 글자가 글상자 위에서 3.0 ~ 22.0에 있다. 옮기기 전에는 약 1pt 아래(4.3 ~ 22.7)였다.
    @Test
    func 섹션_제목_글자가_시안_높이에_그려진다() throws {
        let view = Text(verbatim: "팝업 소개").popupDetailText(.sectionTitle)
        let ink = try #require(Self.inkRows(of: view))

        #expect(abs((ink.top + ink.bottom) / 2 - 12.5) <= 0.5, "\(ink)")
    }

    /// 지도 마커 그림은 시안(2623:5528)처럼 동그라미 30 · 간격 4 · 이름표 19라 높이가 53이고, 그림자 여백 10을 위아래로 더한다 (D-28).
    /// 이름이 길어도 이름표는 최대 너비를 넘지 않고 한 줄이다.
    @Test(arguments: ["모락절미", "스위트스팟 SPIN-OFF 26 10월 세션 공간이 브랜드와 오프라인 경험을 만드는 방법"])
    func 지도_마커는_이름_길이와_상관없이_시안_높이다(name: String) throws {
        // 그림 크기는 픽셀 단위로 올림되므로 실제 기기 배율(3)로 잰다.
        let image = try #require(PopupMapMarkerView.makeImage(name: name, scale: 3))

        #expect(abs(image.size.height - (53 + 20)) < 0.5, "\(image.size)")
        #expect(image.size.width <= PopupDetailLayout.markerLabelMaxWidth + 20.5, "\(image.size)")
    }

    /// 짧은 이름은 이름표가 글자에 맞게 줄어든다. 시안 "모락절미" 이름표는 너비 56이다.
    @Test
    func 지도_마커_이름표는_글자_너비에_맞춘다() throws {
        let image = try #require(PopupMapMarkerView.makeImage(name: "모락절미", scale: 2))

        #expect(abs(image.size.width - (56 + 20)) <= 1, "\(image.size)")
    }

    /// 마커가 가리키는 점은 동그라미 가운데이고, 마커 전체 가운데보다 `ringCenterOffset`만큼 위다.
    @Test
    func 지도_마커는_동그라미_가운데가_팝업_위치를_가리킨다() {
        let imageHeight: CGFloat = 73
        let anchorY = PopupMapMarkerView.anchor(imageHeight: imageHeight).y * imageHeight

        #expect(abs(anchorY - 25) < 0.01)
        #expect(abs(imageHeight / 2 - anchorY - PopupMapMarkerView.ringCenterOffset) < 0.01)
    }

    /// 화면에 붙기 전에는 배율이 정해지지 않았을 수 있다. 배율이 바뀌면 이름이 같아도 마커를 다시 그려 흐리게 남지 않는다.
    @Test
    func 지도_마커는_화면_배율이_바뀌면_다시_그린다() {
        let view = PopupLocationMapContainerView()

        view.show(latitude: 37.5, longitude: 127, name: "모락절미", displayScale: 0)
        #expect(view.markerImage.scale == 1)

        view.show(latitude: 37.5, longitude: 127, name: "모락절미", displayScale: 3)
        #expect(view.markerImage.scale == 3)
    }

    /// 추천 대상은 줄마다 항목 하나로 나눠 시안처럼 항목 사이를 띄운다. 글자는 바꾸지 않고 빈 줄만 버린다 (D-23).
    @Test
    func 추천_대상은_줄마다_항목_하나로_나눈다() {
        let items = PopupRecommendedAudienceCard.items(from: "· 전시를 좋아하는 분\n\n· 주말에 성수를 찾는 분 \n")

        #expect(items == ["· 전시를 좋아하는 분", "· 주말에 성수를 찾는 분"])
    }

    /// 그림에서 글자가 있는 첫 줄과 마지막 줄(pt)
    private static func inkRows(of image: CGImage, scale: CGFloat) -> (top: CGFloat, bottom: CGFloat)? {
        let width = image.width
        let height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        let rows = (0..<height).filter { row in
            (0..<width).contains { pixels[(row * width + $0) * 4 + 3] > 128 }
        }
        guard let top = rows.first, let bottom = rows.last else { return nil }
        return (CGFloat(top) / scale, CGFloat(bottom + 1) / scale)
    }

    private static func inkRows(of view: some View) -> (top: CGFloat, bottom: CGFloat)? {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        return renderer.cgImage.flatMap { inkRows(of: $0, scale: 2) }
    }

    private static func inkRows(of label: UILabel) -> (top: CGFloat, bottom: CGFloat)? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = false
        let image = UIGraphicsImageRenderer(bounds: label.bounds, format: format).image { context in
            label.layer.render(in: context.cgContext)
        }
        return image.cgImage.flatMap { inkRows(of: $0, scale: 2) }
    }

    /// 크기가 같고 굵기만 다른 역할끼리 그려 비교한다. SwiftUI로 옮긴 뒤에도 굵기 축 값이 살아 있는지 본다.
    @Test(arguments: [
        (PopupDetailText.infoSecondary, PopupDetailText.more), // 14pt Regular < Medium
        (.body, .directions), // 15pt Regular < Bold
        (.badge, .recommendTitle), // 13pt Medium < Bold
    ])
    func 시안_굵기가_화면에도_그대로_그려진다(lighter: PopupDetailText, heavier: PopupDetailText) {
        let string = "팝업 소개 Popup 2026"
        let light = Self.inkAmount(of: Text(verbatim: string).popupDetailText(lighter))
        let heavy = Self.inkAmount(of: Text(verbatim: string).popupDetailText(heavier))

        #expect(light > 0)
        #expect(Double(heavy) > Double(light) * 1.1, "\(lighter) \(light) vs \(heavier) \(heavy)")
    }
}
