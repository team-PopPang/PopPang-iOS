import ComposableArchitecture
import Core
import DSKit
import SwiftUI
import UIKit
import UserNotifications
import WebKit

public struct ProfileFeatureView: View {
    let store: StoreOf<ProfileFeature>
    @State private var showPermissionAlert = false
    /// 기기 설정에서 알림을 껐다. 스위치를 켜 두어도 알림이 오지 않으므로 화면에서 알려 준다.
    @State private var isDeviceNotificationDenied = false

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    private let email = SupportEmail(
        toAddress: "poppang.app@gmail.com",
        title: String(localized: "팝팡 문의사항", bundle: .module),
        messageHeader: String(localized: "문의사항을 입력해주세요.", bundle: .module)
    )
    private let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""

    public init(store: StoreOf<ProfileFeature>) {
        self.store = store
    }

    public var body: some View {
        VStack(spacing: 0) {
            CustomNavigationBar {
                Text("마이페이지", bundle: .module)
                    .ppStyleFont(.scdream(.medium, size: 18))
                    .foregroundStyle(Color.mainBlack)

                Spacer()

                IconButton {
                    store.send(.alertTapped)
                }
            }

            VStack(spacing: 20) {
                NavigationButton(
                    title: store.nickname,
                    buttonType: .navigation,
                    font: .bold,
                    size: 15
                ) {
                    store.send(.profileSettingTapped)
                }
                .padding(.horizontal, 24)

                Rectangle()
                    .fill(Color.mainGray5)
                    .frame(height: 2)

                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("키워드 알림", bundle: .module)
                            .ppStyleFont(.scdream(.regular, size: 12))
                        keywordAlertDescription
                            .ppStyleFont(.scdream(.light, size: 10))
                    }

                    Spacer()

                    Toggle(
                        "",
                        isOn: Binding(
                            get: { store.localIsAlerted },
                            set: { handleToggleChange($0) }
                        )
                    )
                        .labelsHidden()
                        .tint(.mainOrange)
                        .disabled(store.isLoading)
                }
                .padding(.horizontal, 24)

                NavigationButton(title: String(localized: "공지사항", bundle: .module), buttonType: .navigation) {
                    store.send(.notificationsTapped)
                }
                .padding(.horizontal, 24)

                NavigationButton(title: String(localized: "문의하기", bundle: .module), buttonType: .navigation) {
                    email.send(openURL: openURL)
                }
                .padding(.horizontal, 24)

                NavigationButton(title: String(localized: "개인정보처리방침", bundle: .module), buttonType: .navigation) {
                    store.send(.serviceTermsTapped)
                }
                .padding(.horizontal, 24)

                if let errorMessage = store.errorMessage {
                    Text(errorMessage)
                        .ppStyleFont(.scdream(.regular, size: 12))
                        .foregroundStyle(Color.mainRed)
                        .padding(.horizontal, 24)
                }
            }
            .padding(.top, 20)

            Spacer()

            HStack {
                Spacer()
                Text("버전: \(appVersion)", bundle: .module)
                    .ppStyleFont(.scdream(.regular, size: 12))
                    .foregroundStyle(Color.mainGray2)
            }
            .padding(.trailing, 24)
                .padding(.bottom, 24)
        }
        .alert(Text("알림 허용", bundle: .module), isPresented: $showPermissionAlert) {
            Button(String(localized: "설정으로 이동", bundle: .module)) {
                guard let url = URL(string: UIApplication.openSettingsURLString),
                      UIApplication.shared.canOpenURL(url)
                else { return }
                UIApplication.shared.open(url)
            }
            Button(String(localized: "다음에 하기", bundle: .module), role: .cancel) {}
        } message: {
            Text("팝업스토어 키워드 알림을 받으려면 알림 권한을 허용해 주세요.", bundle: .module)
        }
        // 설정 앱에서 권한을 바꾸고 돌아와도 문구가 맞도록 앱이 다시 활성화될 때마다 확인한다.
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            isDeviceNotificationDenied = status == .denied
        }
    }

    private var keywordAlertDescription: Text {
        if store.localIsAlerted && isDeviceNotificationDenied {
            Text("기기 알림이 꺼져 있어 받을 수 없어요. 설정에서 켜 주세요.", bundle: .module)
        } else {
            Text("키워드의 팝업이 등록되면 안내해 드립니다.", bundle: .module)
        }
    }

    private func handleToggleChange(_ newValue: Bool) {
        // 기기 알림 권한은 켤 때만 필요하다. 권한이 없어도 끌 수는 있어야 한다.
        guard newValue else {
            store.send(.alertStatusChanged(false))
            return
        }

        UNUserNotificationCenter.current().getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .denied:
                DispatchQueue.main.async {
                    showPermissionAlert = true
                }
            case .notDetermined:
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    DispatchQueue.main.async {
                        if granted {
                            store.send(.alertStatusChanged(newValue))
                        } else {
                            isDeviceNotificationDenied = true
                            showPermissionAlert = true
                        }
                    }
                }
            case .authorized, .provisional, .ephemeral:
                DispatchQueue.main.async {
                    store.send(.alertStatusChanged(newValue))
                }
            @unknown default:
                break
            }
        }
    }
}

public struct ProfileSettingFeatureView: View {
    let store: StoreOf<ProfileSettingFeature>
    @State private var showWithdrawAlert = false
    @State private var draftNickname = ""
    @FocusState private var isFocused: Bool
    // @Environment(\.dismiss) private var dismiss

    public init(store: StoreOf<ProfileSettingFeature>) {
        self.store = store
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                RoundedTextField(
                    placeholder: String(localized: "닉네임을 입력해 주세요", bundle: .module),
                    text: $draftNickname,
                    validationState: store.validationState
                )
                .focused($isFocused)

                Button {
                    store.send(.validateNicknameTapped)
                } label: {
                    Text("중복확인", bundle: .module)
                        .font(.scdream(.medium, size: 12))
                        .frame(width: 100, height: 48)
                        .foregroundStyle(Color.mainWhite)
                        .background(Color.mainOrange)
                        .cornerRadius(5)
                }
                .disabled(store.isLoading)
            }

            validationMessage

            if let errorMessage = store.errorMessage {
                Text(errorMessage)
                    .font(.scdream(.medium, size: 12))
                    .foregroundStyle(Color.mainRed)
                    .padding(.top, 5)
            }

            Button {
                store.send(.logoutTapped)
            } label: {
                Text("로그아웃", bundle: .module)
                    .frame(height: 22)
                    .ppStyleFont(.scdream(.regular, size: 12))
                    .foregroundStyle(Color.subBlack)
            }
            .disabled(store.isWithdrawing)
            .padding(.top, 20)

            Button {
                showWithdrawAlert = true
            } label: {
                Text("회원탈퇴", bundle: .module)
                    .frame(height: 22)
                    .ppStyleFont(.scdream(.regular, size: 10))
                    .foregroundStyle(Color.mainGray2)
            }
            .disabled(store.isWithdrawing)
            .padding(.top, 4)

            Spacer()

            MainOrangeButton(
                buttonTitle: String(localized: "닉네임 변경", bundle: .module),
                buttonColor: store.validationState == .success ? Color.mainOrange : Color.mainGray2
            ) {
                isFocused = false
                store.send(.updateNicknameTapped)
            }
            .disabled(store.validationState != .success || store.isLoading)
            .opacity(store.validationState == .success ? 1.0 : 0.8)
            .padding(.bottom, 20)
        }
        .padding(.top, 24)
        .padding(.horizontal, 24)
        .ppBackNavigationBar(title: String(localized: "프로필 설정", bundle: .module)) {
            store.send(.backTapped)
        }
        .onAppear {
            draftNickname = store.newNickname
        }
        .onChange(of: draftNickname) { _, newValue in
            store.send(.nicknameChanged(newValue))
        }
        .alert(Text("회원 탈퇴", bundle: .module), isPresented: $showWithdrawAlert) {
            Button(String(localized: "탈퇴하기", bundle: .module), role: .destructive) {
                store.send(.withdrawTapped)
            }
            Button(String(localized: "취소", bundle: .module), role: .cancel) {}
        } message: {
            Text("탈퇴 시 모든 데이터가 삭제되며 복구할 수 없습니다.", bundle: .module)
        }
    }

    @ViewBuilder
    private var validationMessage: some View {
        if !store.newNickname.isEmpty {
            switch store.validationState {
            case .success:
                Text("사용 가능한 닉네임입니다.", bundle: .module)
                    .font(.scdream(.medium, size: 12))
                    .foregroundStyle(Color.mainGreen)
                    .padding(.top, 5)
            case .duplicate:
                Text("이미 사용 중인 닉네임입니다.", bundle: .module)
                    .font(.scdream(.medium, size: 12))
                    .foregroundStyle(Color.mainRed)
                    .padding(.top, 5)
            case .invalidSpace:
                Text("공백은 사용할 수 없습니다.", bundle: .module)
                    .font(.scdream(.medium, size: 12))
                    .foregroundStyle(Color.mainRed)
                    .padding(.top, 5)
            case .tooShort:
                Text("2글자 이하는 사용할 수 없습니다.", bundle: .module)
                    .font(.scdream(.medium, size: 12))
                    .foregroundStyle(Color.mainRed)
                    .padding(.top, 5)
            case .checking:
                Text("확인 중입니다.", bundle: .module)
                    .font(.scdream(.medium, size: 12))
                    .foregroundStyle(Color.mainGray)
                    .padding(.top, 5)
            default:
                EmptyView()
            }
        }
    }
}

public struct NotificationFeatureView: View {
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        WebView(url: ExternalLinkConfig.notificationURL)
            .ppBackNavigationBar(title: String(localized: "공지사항", bundle: .module)) {
                dismiss()
            }
    }
}

public struct ServiceTermsFeatureView: View {
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        WebView(url: ExternalLinkConfig.serviceTermsURL)
            .ppBackNavigationBar(title: String(localized: "개인정보처리방침", bundle: .module)) {
                dismiss()
            }
    }
}

private struct NavigationButton: View {
    enum ButtonType {
        case navigation
        case toggle
    }

    var title: String
    var subTitle: String?
    var buttonType: ButtonType
    var font: UIFont.SCDream
    var size: CGFloat
    var color: Color
    var action: () -> Void
    @Binding var isOn: Bool

    init(
        title: String,
        subTitle: String? = nil,
        buttonType: ButtonType,
        font: UIFont.SCDream = .regular,
        size: CGFloat = 12,
        color: Color = .subBlack,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.subTitle = subTitle
        self.buttonType = buttonType
        self.font = font
        self.size = size
        self.color = color
        self.action = action
        self._isOn = .constant(false)
    }

    init(
        title: String,
        subTitle: String? = nil,
        buttonType: ButtonType,
        font: UIFont.SCDream = .regular,
        size: CGFloat = 12,
        color: Color = .subBlack,
        isOn: Binding<Bool>,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.subTitle = subTitle
        self.buttonType = buttonType
        self.font = font
        self.size = size
        self.color = color
        self._isOn = isOn
        self.action = action
    }

    private var content: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .ppStyleFont(.scdream(font, size: size))

                if let subTitle {
                    Text(subTitle)
                        .ppStyleFont(.scdream(.light, size: 10))
                }
            }
            .foregroundStyle(color)

            Spacer()

            if buttonType == .navigation {
                DSKitResource.image("navigationButton")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 16, height: 16)
            } else {
                Toggle("", isOn: $isOn)
                    .labelsHidden()
                    .tint(.mainOrange)
            }
        }
    }

    var body: some View {
        if buttonType == .navigation {
            Button(action: action) {
                content
            }
        } else {
            content
                .onChange(of: isOn) { _, _ in
                    action()
                }
        }
    }
}

private struct SupportEmail {
    let toAddress: String
    let title: String
    let messageHeader: String

    var body: String {
        """
        \(messageHeader)
    """
    }

    func send(openURL: OpenURLAction) {
        let urlString = "mailto:\(toAddress)?subject=\(title.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "")&body=\(body.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "")"
        guard let url = URL(string: urlString) else { return }
        openURL(url) { accepted in
            if !accepted {
                print("""
                This device does not support email
                \(body)
                """)
            }
        }
    }
}

private struct WebView: UIViewRepresentable {
    let url: URL?

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.backgroundColor = .white
        webView.scrollView.isScrollEnabled = true
        webView.navigationDelegate = context.coordinator
        if let url {
            webView.load(URLRequest(url: url))
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        if let url, uiView.url != url {
            uiView.load(URLRequest(url: url))
        }
    }

    func makeCoordinator() -> WebCoordinator {
        WebCoordinator()
    }

    final class WebCoordinator: NSObject, WKNavigationDelegate {}
}
