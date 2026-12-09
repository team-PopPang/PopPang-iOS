import CoreText
import SwiftUI
import Testing
import UIKit
@testable import PopupDetailFeatureV2

/// 상세 화면 글자 역할이 Figma 시안처럼 그려지는지 본다 (D-20, D-21).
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

    @Test(arguments: [PopupDetailText.badge, .sectionTitle, .sectionTitleLarge, .infoPrimary, .body, .cardChip, .openBadge])
    func 한_줄_글상자_높이가_시안_행간과_같다(text: PopupDetailText) {
        let height = Self.size(of: Text(verbatim: "팝업 1").popupDetailText(text)).height

        #expect(abs(height - text.lineHeight) < 0.5, "\(text): \(height)")
    }

    /// SwiftUI는 음수 줄 간격(`lineSpacing`)을 0으로 다뤄서, 시안 행간(36)이 글꼴 기본 줄 높이(37.65)보다 작은
    /// 두 줄 제목은 줄 사이 한 번만큼(1.65pt) 시안보다 높다. 위아래 여백은 줄어 한 줄일 때는 시안과 같다 (D-21).
    /// 이 테스트가 실패하면 SwiftUI가 음수 줄 간격을 받기 시작한 것이니 시안 높이(72)로 기대값을 바꾼다.
    @Test
    func 두_줄_제목은_줄_사이만_글꼴_기본_간격이_남는다() {
        let text = PopupDetailText.title
        let height = Self.size(of: Text(verbatim: "스위트스팟\n10월 세션").popupDetailText(text)).height
        let expected = text.lineHeight * 2 + (text.font.lineHeight - text.lineHeight)

        #expect(abs(height - expected) < 0.5, "2줄 제목: \(height), 기대: \(expected)")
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
