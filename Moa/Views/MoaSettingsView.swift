import SwiftUI
import LeeoKit

/// 새 디자인의 설정. 앨범 목록 위 막대에 흩어져 있던 것(앱 소개 · 소개하기 · 응원 · 백업)과
/// 앞으로 만들 기능, 의견 보내기를 한 목록에 모은다. 백업 및 복원은 `LeeoSupportSection` 이 단다.
struct MoaSettingsView: View {
    let showOnboarding: () -> Void

    var body: some View {
        List {
            Section {
                Button(action: showOnboarding) {
                    Label("앱 소개", systemImage: "questionmark.circle")
                }
                NavigationLink { LeeoRoadmapView<MoaSpec>() } label: {
                    Label(LeeoRoadmapText.entry, systemImage: "list.star")
                }
            }
            Section {
                // 의견 보내기 · 리뷰 · Siri와 단축어 · 개인정보 · 백업 및 복원 · 버전
                LeeoSupportSection<MoaSpec>()
                // 친구에게 소개하기 — App Store ID 가 생기면 나타난다.
                LeeoShareAppLink<MoaSpec>()
                // 개발자 응원하기 — 판매 중인 팁이 있어야 나타난다.
                LeeoTipJarLink<MoaSpec>(tipJar: MoaSpec.tipJar)
            }
        }
        .navigationTitle("설정")
        .navigationBarTitleDisplayMode(.inline)
    }
}
