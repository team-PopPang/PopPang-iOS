import ComposableArchitecture
import Domain
import Foundation
import NMapsMap
import PopupDetailFeatureV2
import SwiftUI

/// `-demoDetail notFound`면 없는 팝업 화면을 띄운다. `-demoDetail failed`면 첫 요청이 실패하고
/// 로딩을 유지한 채 자동으로 다시 요청해 내용을 보여 준다. 인자가 없으면 1초 로딩 뒤 내용을 보여 준다.
///
/// 실제 앱처럼 `NavigationStack`에서 상세를 push로 연다. 그래야 상세의 뒤로 가기 버튼(툴바)이 보인다.
/// 실행하면 상세가 바로 열린 상태로 시작하고, 뒤로 가면 시작 화면에서 다시 열 수 있다.
/// 카드 선택 · 더보기는 상세가 delegate로 알리고, 앱에서는 탭 공통 스택(`MainTabFeature`)이 화면을 쌓는다.
/// 데모는 같은 delegate를 받는 작은 스택(`PopupDetailDemoFeature`)으로 더보기 목록과 카드 상세를 쌓는다.
/// 가짜 client는 데모 전체가 하나를 함께 써서, `-demoDetail failed`는 처음 연 상세의 첫 요청만 실패한다.
@main
struct PopupDetailFeatureV2DemoApp: App {
    /// 앱(`AppSDKInitializer`)처럼 지도 키를 먼저 넣어야 지도 미리보기가 그려진다.
    /// Secrets.xcconfig가 없어 값이 비거나 치환되지 않았으면 넣지 않고, 지도 상자는 격자만 보인다.
    init() {
        if let clientID = Bundle.main.object(forInfoDictionaryKey: "NMFClientID") as? String,
           clientID.isEmpty == false,
           clientID.hasPrefix("$(") == false {
            NMFAuthManager.shared().ncpKeyId = clientID
        }
    }

    var body: some Scene {
        WindowGroup {
            PopupDetailDemoRootView()
        }
    }
}

/// 데모 화면 스택. 앱의 탭 공통 스택(`MainTabFeature`)처럼 상세와 더보기 목록의 delegate를 받아 화면을 쌓는다.
@Reducer
struct PopupDetailDemoFeature {
    @Reducer
    enum Path {
        case detail(PopupDetailFeature)
        case collection(PopupCollectionFeature)
    }

    @ObservableState
    struct State {
        /// 실행하면 데모 상세가 바로 열린 상태로 시작한다.
        var path = StackState<Path.State>([.detail(.init(popupUuid: PopupDetail.popupDetailDemo.popupUuid))])
    }

    enum Action {
        case openDetailTapped
        case path(StackActionOf<Path>)
    }

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .openDetailTapped:
                state.path.append(.detail(.init(popupUuid: PopupDetail.popupDetailDemo.popupUuid)))
                return .none

            case let .path(.element(_, action: .detail(.delegate(.moreTapped(kind, popups))))):
                state.path.append(.collection(.init(kind: kind, popups: popups)))
                return .none

            case let .path(.element(_, action: .detail(.delegate(.popupSelected(popupUuid))))),
                 let .path(.element(_, action: .collection(.delegate(.popupSelected(popupUuid))))):
                state.path.append(.detail(.init(popupUuid: popupUuid)))
                return .none

            case let .path(.element(id, action: .detail(.delegate(.deactivated)))):
                state.path.pop(from: id)
                return .none

            case .path:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
    }
}

private struct PopupDetailDemoRootView: View {
    /// 실행 인자는 처음에 한 번만 읽고, 가짜 client는 데모 전체가 하나를 함께 쓴다.
    @State private var store = Store(initialState: PopupDetailDemoFeature.State()) {
        PopupDetailDemoFeature()
    } withDependencies: {
        $0.popupDetailClient = .demo(mode: DemoDetailMode.fromLaunchArguments())
    }

    var body: some View {
        PopupDetailDemoStackView(store: store)
    }
}

private struct PopupDetailDemoStackView: View {
    @Bindable var store: StoreOf<PopupDetailDemoFeature>

    var body: some View {
        NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
            Button("팝업 상세 열기") {
                store.send(.openDetailTapped)
            }
            .navigationTitle("PopupDetail 데모")
        } destination: { store in
            switch store.case {
            case .detail(let store):
                PopupDetailFeatureView(store: store)
            case .collection(let store):
                PopupCollectionFeatureView(store: store)
            }
        }
    }
}

private extension PopupDetailClient {
    /// 데모용 가짜 client. 데모 전체가 하나를 함께 쓰므로 실패 모드는 처음 연 상세의 첫 요청에만 적용된다.
    static func demo(mode: DemoDetailMode) -> Self {
        let attempts = DemoAttemptCounter()
        return PopupDetailClient(
            getPopupDetail: { _ in
                try await Task.sleep(for: .seconds(1))
                let attempt = attempts.next()
                switch mode {
                case .notFound:
                    throw PopupError.notFound
                case .failed where attempt == 1:
                    throw PopupError.failed
                case .failed, .success:
                    return .popupDetailDemo
                }
            },
            increaseViewCount: { _ in },
            getRelatedPopupList: { _ in
                Popup.relatedPopupDetailDemoList
            },
            getNearbyPopupList: { _ in
                Popup.nearbyPopupDetailDemoList
            },
            addFavorite: { _ in },
            removeFavorite: { _ in },
            deactivatePopup: { _ in }
        )
    }
}

private enum DemoDetailMode {
    case success
    case notFound
    case failed

    static func fromLaunchArguments() -> Self {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-demoDetail"), arguments.indices.contains(index + 1) else {
            return .success
        }
        switch arguments[index + 1] {
        case "notFound": return .notFound
        case "failed": return .failed
        default: return .success
        }
    }
}

/// 데모의 다시 시도 확인용. 몇 번째 요청인지 센다.
private final class DemoAttemptCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0

    func next() -> Int {
        lock.withLock {
            count += 1
            return count
        }
    }
}

private extension PopupDetail {
    static let popupDetailDemo = PopupDetail(
        popupUuid: "popup-detail-demo",
        name: "더현대 서울 x 도시크랩",
        // 운영 중인 팝업처럼 오늘을 포함한 기간으로 둔다. "운영 중" 배지는 지금 숨겨 두었다(D-24).
        startDate: .popupDetailDemoDate(daysFromToday: -7),
        endDate: .popupDetailDemoDate(daysFromToday: 30),
        openTime: "10:00",
        closeTime: "22:00",
        address: "서울 영등포구 여의도동",
        roadAddress: "서울 영등포구 여의대로 108 지하2층",
        region: "서울",
        latitude: 37.5259,
        longitude: 126.9284,
        instaPostId: nil,
        instaPostUrl: "https://www.instagram.com/",
        captionSummary: """
        🦀 더현대 서울 x 도시크랩 팝업
        📍 더현대 서울
        📅 7.24 ~ 7.31
        🕒 운영시간 미기재

        푸드 팝업으로 진행되는 행사입니다.
        게살 내장볶음밥과 칠리새우 세트 메뉴가 소개되어 있어요.
        넛츠그린 스파클링 음료도 함께 만나볼 수 있습니다.
        만원대 구성으로 가볍게 즐기기 좋습니다.
        짧은 기간 동안 열리는 만큼 현장 분위기도 빠르게 지나갈 것 같아요.
        맛있는 메뉴를 중심으로 구성된 캐주얼한 팝업입니다.
        """,
        imageUrlList: [
            "https://poppang.co.kr/images/20251021-165057_18386722330126645/LH_메이커스_스튜디오_팝업스토어_소문내기_이벤트_1.jpg",
            "https://poppang.co.kr/images/20251021-165057_18386722330126645/LH_메이커스_스튜디오_팝업스토어_소문내기_이벤트_2.jpg",
        ],
        mediaType: .carousel,
        favoriteCount: 52,
        viewCount: 244,
        isFavorited: false,
        recommendList: ["디저트"],
        sourceLink: URL(string: "https://www.instagram.com/").map(PopupSourceLink.instagram),
        recommendedAudience: """
        · 여의도 근처에서 가볍게 식사할 곳을 찾는 분
        · 짧은 기간에만 열리는 푸드 팝업을 좋아하는 분
        """
    )
}

private extension Popup {
    /// "이런 팝업은 어때요?" 카드. 가로로 넘기는 모습을 볼 수 있게 5개를 둔다.
    static let relatedPopupDetailDemoList: [Popup] = [
        demoCard(id: "related-1", name: "여의도 디저트 팝업", category: "디저트", from: (8, 1), to: (8, 7), imageIndex: 1),
        demoCard(id: "related-2", name: "성수 향수 공방 팝업", category: "뷰티", from: (8, 5), to: (8, 18), imageIndex: 2),
        demoCard(id: "related-3", name: "한남 빈티지 마켓", category: "패션", from: (8, 9), to: (8, 24), imageIndex: 1),
        demoCard(id: "related-4", name: "잠실 캐릭터 굿즈 팝업", category: "캐릭터", from: (8, 12), to: (8, 31), imageIndex: 2),
        demoCard(id: "related-5", name: "을지로 사진관 팝업", category: "라이프", from: (8, 15), to: (9, 6), imageIndex: 1),
    ]

    /// "이 근처 다른 팝업" 카드. 5개를 둔다.
    static let nearbyPopupDetailDemoList: [Popup] = [
        demoCard(id: "nearby-1", name: "여의도 한강 굿즈 팝업", category: "굿즈", from: (8, 3), to: (8, 20), imageIndex: 2),
        demoCard(id: "nearby-2", name: "IFC 베이커리 페어", category: "푸드", from: (8, 6), to: (8, 16), imageIndex: 1),
        demoCard(id: "nearby-3", name: "여의도 북 큐레이션", category: "라이프", from: (8, 10), to: (8, 28), imageIndex: 2),
        demoCard(id: "nearby-4", name: "더현대 키링 팝업", category: "굿즈", from: (8, 14), to: (8, 30), imageIndex: 1),
        demoCard(id: "nearby-5", name: "여의나루 플리마켓", category: "패션", from: (8, 20), to: (9, 3), imageIndex: 2),
    ]

    /// 카드에 보이는 값(포스터, 카테고리, 이름, 기간)만 바꾼 데모 팝업. 포스터는 데모 상세 사진 2장을 번갈아 쓴다.
    static func demoCard(
        id: String,
        name: String,
        category: String,
        from start: (month: Int, day: Int),
        to end: (month: Int, day: Int),
        imageIndex: Int
    ) -> Popup {
        Popup(
            popupUuid: "\(id)-popup-detail-demo",
            name: name,
            startDate: .popupDetailDemoDate(year: 2026, month: start.month, day: start.day),
            endDate: .popupDetailDemoDate(year: 2026, month: end.month, day: end.day),
            openTime: "11:00",
            closeTime: "20:00",
            address: "서울 영등포구 여의도동",
            roadAddress: "서울 영등포구 여의대로 108",
            region: "서울",
            latitude: 37.5259,
            longitude: 126.9284,
            instaPostId: nil,
            instaPostUrl: nil,
            captionSummary: "팝업 상세 화면의 카드 확인을 위한 데모입니다.",
            imageUrlList: [
                "https://poppang.co.kr/images/20251021-165057_18386722330126645/LH_메이커스_스튜디오_팝업스토어_소문내기_이벤트_\(imageIndex).jpg",
            ],
            mediaType: .image,
            favoriteCount: 0,
            viewCount: 0,
            isFavorited: false,
            recommendList: [category]
        )
    }
}

private extension Date {
    static func popupDetailDemoDate(daysFromToday days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: Calendar.current.startOfDay(for: Date())) ?? Date()
    }

    static func popupDetailDemoDate(
        year: Int,
        month: Int,
        day: Int
    ) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul") ?? .current

        return calendar.date(
            from: DateComponents(
                year: year,
                month: month,
                day: day
            )
        ) ?? .distantPast
    }
}
