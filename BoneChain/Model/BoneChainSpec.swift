import Foundation
import LeeoKit

/// LeeoKit 계약. 의견 · 리뷰 요청 · 사용 통계 · 크래시 진단 · 백업이 여기서 켜진다.
/// 학습 기록과 직접 만든 내용은 보내지 않는다.
enum BoneChainSpec: LeeoAppSpec {
    static let appName = "간호 암기"
    static let developerEmail = "leeo@kakao.com"
    static let appStoreID: String? = "6852267911"

    static let feedback = LeeoFeedbackConfig(
        containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
        appIdentifier: "com.leeo.BoneChain"
    )

    private static let isKorean = Bundle.main.preferredLocalizations.first == "ko"
    static let legal = LeeoLegalConfig(
        privacyURL: URL(string: "https://m1zz.github.io/BoneChain/\(isKorean ? "" : "en/")privacy.html")!,
        supportURL: URL(string: "https://m1zz.github.io/BoneChain/\(isKorean ? "" : "en/")support.html")!,
        createsAccounts: false
    )

    static let monetization = LeeoMonetization.free
    static let analytics: any LeeoAnalytics = LeeoUsageAnalytics(spec: BoneChainSpec.self)

    static let capabilities = LeeoCapabilities(
        implemented: [.crashReporting, .analytics, .feedbackChannel, .policyLinks, .supportPage, .darkMode, .automatedTests],
        notApplicable: [.accountDeletion: "계정이 없다."]
    )

    /// 설정 ▸ 앞으로 만들 기능. id 는 바꾸지 않는다.
    static var roadmap: [LeeoRoadmapItem] {[
        .init(id: "cards.more", status: .planned,
              title: String(localized: "과목 카드 더 채우기"),
              detail: String(localized: "과목마다 카드를 늘리고, 약어와 진료과 용어를 더합니다.")),
    ]}
}
