import CoreText
import UIKit

public extension UIFont {
    /// Noto Sans KR 굵기. Figma 시안을 그대로 따르는 화면(팝업 상세 v2)만 쓴다. 앱 기본 글꼴은 S-Core Dream(`UIFont.scdream`)이다.
    /// 글꼴 파일은 굵기 축(wght) 하나에 모든 굵기를 담은 가변 글꼴(`Resources/Fonts/NotoSansKR-Variable.ttf`, OFL 1.1)이다.
    enum NotoSansKR: CaseIterable {
        case regular
        case medium
        case bold

        /// 가변 글꼴의 굵기 축 값. Figma의 Regular · Medium · Bold와 같다.
        public var weightAxisValue: CGFloat {
            switch self {
            case .regular: 400
            case .medium: 500
            case .bold: 700
            }
        }

        fileprivate var systemWeight: UIFont.Weight {
            switch self {
            case .regular: .regular
            case .medium: .medium
            case .bold: .bold
            }
        }
    }

    static func notoSansKR(_ weight: NotoSansKR, size: CGFloat) -> UIFont {
        NotoSansKRFont.font(weight, size: size)
    }
}

/// 가변 글꼴을 한 번 등록하고, 굵기 축 값을 넣은 글꼴을 만든다.
/// Noto Sans KR에 없는 글자(일본 신자체 한자 営 · 読 등)는 화면 언어에 맞는 시스템 고딕으로 채운다(`Docs/development/localization.md`의 글꼴 절).
private enum NotoSansKRFont {
    private static let fileName = "NotoSansKR-Variable"
    /// 굵기 축 태그 'wght'
    private static let weightAxis = NSNumber(value: 0x7767_6874)
    private static let cache = NSCache<NSString, UIFont>()
    /// 화면 문구의 언어. 빠진 한자를 이 언어의 글자 모양으로 고른다.
    private static let language = Bundle.module.preferredLocalizations.first ?? "ko"
    /// 등록한 글꼴의 PostScript 이름. 파일을 찾지 못하면 `nil`이다.
    private static let postScriptName: String? = register()

    static func font(_ weight: UIFont.NotoSansKR, size: CGFloat) -> UIFont {
        let key = "\(weight)-\(size)" as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }

        guard let postScriptName else {
            assertionFailure("Failed to load Noto Sans KR font: \(fileName)")
            return .systemFont(ofSize: size, weight: weight.systemWeight)
        }

        let system = UIFont.systemFont(ofSize: size, weight: weight.systemWeight)
        let cascadeList = CTFontCopyDefaultCascadeListForLanguages(system as CTFont, [language] as CFArray) as? [UIFontDescriptor] ?? []
        let descriptor = UIFontDescriptor(fontAttributes: [
            .name: postScriptName,
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [weightAxis: NSNumber(value: Double(weight.weightAxisValue))],
            .cascadeList: cascadeList,
        ])
        let font = UIFont(descriptor: descriptor, size: size)
        cache.setObject(font, forKey: key)
        return font
    }

    private static func register() -> String? {
        let bundle = Bundle(for: NotoSansKRBundleToken.self)
        guard let url = bundle.url(forResource: fileName, withExtension: "ttf", subdirectory: "Fonts")
            ?? bundle.url(forResource: fileName, withExtension: "ttf")
        else { return nil }

        let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor] ?? []
        guard let name = descriptors.first.flatMap({ CTFontDescriptorCopyAttribute($0, kCTFontNameAttribute) as? String }) else {
            return nil
        }

        if UIFont(name: name, size: 12) == nil {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        return name
    }
}

private final class NotoSansKRBundleToken {}
