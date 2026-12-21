import SwiftUI
import LeeoKit

/// 새 디자인의 설정. 앨범 목록 위 막대에 흩어져 있던 것(앱 소개 · 소개하기 · 응원 · 백업)과
/// 앞으로 만들 기능, 의견 보내기를 한 목록에 모은다. 백업 및 복원은 `LeeoSupportSection` 이 단다.
struct MoaSettingsView: View {
    let showOnboarding: () -> Void

    var body: some View {
        List {
            // 요금제와 응원: 요금제 · 선물이 없는 앱이라 개발자 응원하기 → 내 회원 카드.
            // 응원하기는 판매 중인 팁이 있어야, 회원 카드는 응원한 사람(브론즈부터)에게만 나타난다.
            Section {
                LeeoTipJarLink<MoaSpec>(tipJar: MoaSpec.tipJar)
                LeeoMemberCardRow<MoaSpec>()
            } header: {
                Text(LeeoTipText.planSection)
            }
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
            }
        }
        .navigationTitle("설정")
        .navigationBarTitleDisplayMode(.inline)
    }
}
