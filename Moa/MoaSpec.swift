//
//  MoaSpec.swift
//  Moa
//
//  LeeoKit 계약(LeeoAppSpec) 준수 — 이 앱의 공통 기능 설정값 단일 소스.
//  피드백·리뷰·진단 구현은 전부 LeeoKit 에 있고, 앱은 이 설정만 제공한다.
//
//  ⚠️ recordType/구독 ID는 CloudKit Dashboard·기존 사용자 기기와의 계약이다 — 변경 금지.
//

import Foundation
import LeeoKit

enum MoaSpec: LeeoAppSpec {
    static let appName = "보내죠"
    static let developerEmail = "leeo@kakao.com"

    /// 공용 피드백 허브(FeedbackHub)로 수집 — appIdentifier(번들 ID)로 앱을 구분한다.
    /// 이 컨테이너 권한은 Config/Moa.entitlements 에 있다 (본 앱 타깃만 — 앱 클립은 LeeoKit 을 안 쓴다).
    static let feedback = LeeoFeedbackConfig(
        containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
        appIdentifier: "com.leeo.moa"
    )

    /// 익명 사용 통계 — 설치 수·실행 일수·버전 분포를 FeedbackHub 로 보낸다.
    /// 기본값(LeeoNoopAnalytics)이면 부트스트랩이 아무것도 안 보낸다.
    static let analytics: any LeeoAnalytics = LeeoUsageAnalytics(spec: MoaSpec.self)

    /// 개인정보·지원 페이지 (LeeoKit 3.x 부터 필수). APPSTORE.md (한국어 절) 에 적힌 주소를 그대로 쓴다.
    static let legal = LeeoLegalConfig(
        privacyURL: URL(string: "https://m1zz.github.io/moa/privacy.html")!,
        supportURL: URL(string: "https://m1zz.github.io/moa/")!
    )

    /// 수익모델 (LeeoKit 3.x 부터 필수) — 인앱 결제가 없는 무료 앱.
    static let monetization = LeeoMonetization.free

    /// 앞으로 만들 기능 (설정 ▸ 앞으로 만들 기능). 새 화면 짜임은 원하는 사람만 먼저 켠다 — 기본은 꺼짐.
    static var roadmap: [LeeoRoadmapItem] {[
        .newDesign(),
        .init(id: "invite.widget", status: .building,
              title: NSLocalizedString("초대 QR", comment: "Roadmap item: invite QR widget"),
              detail: NSLocalizedString("지금 모으는 앨범의 QR을 홈 화면에 띄워 옆 사람이 바로 찍게 해요.", comment: "Roadmap item detail: invite QR widget")),
        .init(id: "followup", status: .building,
              title: NSLocalizedString("행사 다음 날 사진 정리 알림", comment: "Roadmap item: next-day reminder"),
              detail: NSLocalizedString("도착한 사진이 남아 있으면 다음 날 아침에 알려 드려요.", comment: "Roadmap item detail: next-day reminder")),
    ]}

    /// 개발자 응원(팁). 소모성 세 가지, 작은 것부터. 기능을 열지 않는다 — 무료 앱이라 혼자 돈다(`startStandalone`).
    @MainActor static let tipJar = LeeoTipJar(config: LeeoTipJarConfig(productIDs: [
        "com.leeo.moa.tip.small", "com.leeo.moa.tip.medium", "com.leeo.moa.tip.large",
    ]))
}
