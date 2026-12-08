import ProjectDescription

let project = Project(
    name: "PopupDetailFeatureV2",
    targets: [
        .target(
            name: "PopupDetailFeatureV2",
            destinations: [.iPhone],
            product: .staticFramework,
            bundleId: "com.poppang.features.popupdetail.v2",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .default,
            sources: ["Sources/**"],
            resources: ["Resources/**"],
            dependencies: [
                .project(target: "Domain", path: "../../Domain"),
                .project(target: "Core", path: "../../Shared/Core"),
                .project(target: "DSKit", path: "../../Shared/DSKit"),
                .project(target: "ThirdParty", path: "../../Shared/ThirdParty"),
            ]
        ),
        .target(
            name: "PopupDetailFeatureV2Demo",
            destinations: [.iPhone],
            product: .app,
            // 네이버 지도 키가 앱 번들 ID에 묶여 있어 데모도 앱과 같은 번들 ID를 쓴다(MapFeatureV2Demo와 같다).
            // 같은 시뮬레이터에 본 앱이 깔려 있으면 데모가 그 앱을 덮어쓴다.
            bundleId: "kr.co.poppang.PopPang",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    // 지도 미리보기(`PopupLocationMapView`)용 네이버 지도 키. 값은 앱의 Secrets.xcconfig에서 온다.
                    "NMFClientID": "$(NMFClientID)",
                    // 본 앱과 같은 언어 목록. 없으면 iOS가 데모 앱을 영어 앱으로 보고 문구를 영어로 띄운다.
                    "CFBundleAllowMixedLocalizations": true,
                    "CFBundleLocalizations": [
                        "ko",
                        "en",
                        "ja",
                    ],
                    "UILaunchScreen": [
                        "UIColorName": "",
                        "UIImageName": "",
                    ],
                ]
            ),
            sources: ["Demo/Sources/**"],
            dependencies: [
                .target(name: "PopupDetailFeatureV2"),
                .project(target: "Domain", path: "../../Domain"),
            ],
            settings: .settings(
                configurations: [
                    .debug(
                        name: "Debug",
                        xcconfig: .relativeToManifest("../../App/Secrets.xcconfig")
                    ),
                    .release(
                        name: "Release",
                        xcconfig: .relativeToManifest("../../App/Secrets.xcconfig")
                    ),
                ]
            )
        ),
        .target(
            name: "PopupDetailFeatureV2Tests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "com.poppang.features.popupdetail.v2.tests",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .default,
            sources: ["Tests/**"],
            dependencies: [
                .target(name: "PopupDetailFeatureV2"),
                .project(target: "Domain", path: "../../Domain"),
                .project(target: "Core", path: "../../Shared/Core"),
                .project(target: "ThirdParty", path: "../../Shared/ThirdParty"),
            ]
        ),
    ],
    schemes: [
        .scheme(
            name: "PopupDetailFeatureV2Demo",
            shared: true,
            buildAction: .buildAction(targets: ["PopupDetailFeatureV2Demo"]),
            runAction: .runAction(executable: .target("PopupDetailFeatureV2Demo"))
        ),
    ]
)
