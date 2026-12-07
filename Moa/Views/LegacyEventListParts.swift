//
//  새 디자인을 모두에게 내는 배포에서 이 파일을 지운다.
//
//  디자인을 바꾸기 전의 앨범 목록 조각: 위 막대 왼쪽의 단추들과 세 가지를 적은 줄.
//  설정 ▸ 앞으로 만들 기능 ▸ 새 디자인 미리 써 보기(`design.new`)를 켜지 않았을 때 보인다.
//

import SwiftUI
import LeeoKit

struct LegacyLeadingButtons: View {
    let showOnboarding: () -> Void

    var body: some View {
        Button(action: showOnboarding) {
            Image(systemName: "questionmark.circle")
        }
        .accessibilityLabel("앱 소개")
        // 친구에게 소개하기 — App Store ID 가 생기면 나타난다.
        LeeoShareAppLink<MoaSpec>()
        // 개발자 응원하기 — 설정 화면이 없어 여기서 시트로 연다. 판매 중인 팁이 있어야 나타난다.
        TipJarButton(tipJar: MoaSpec.tipJar)
        // 백업 및 복원 — 설정 화면이 없어 여기서 연다.
        NavigationLink { LeeoVaultView(appName: MoaSpec.displayName) } label: {
            Label(LeeoVaultText.entry, systemImage: "externaldrive.badge.timemachine")
        }
        // 앞으로 만들 기능 — 새 디자인을 먼저 켜 보는 스위치가 여기 있다.
        NavigationLink { LeeoRoadmapView<MoaSpec>() } label: {
            Label(LeeoRoadmapText.entry, systemImage: "list.star")
        }
    }
}

private struct TipJarButton: View {
    @ObservedObject var tipJar: LeeoTipJar
    @State private var isShowing = false

    var body: some View {
        if tipJar.isAvailable {
            Button {
                isShowing = true
            } label: {
                Image(systemName: "heart")
            }
            .accessibilityLabel(LeeoTipText.entry)
            .sheet(isPresented: $isShowing) {
                NavigationStack {
                    LeeoTipJarView<MoaSpec>(tipJar: tipJar)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button { isShowing = false } label: { Label("닫기", systemImage: "xmark") }
                            }
                        }
                }
            }
        }
    }
}

struct LegacyEventRow: View {
    let event: HostedEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(event.name)
                .font(.headline)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }

    private var subtitle: String {
        let count = String(localized: "멤버 \(event.memberCount)명 · 사진 \(event.receivedCount)개")
        guard let last = event.lastReceivedAt else { return count }
        return String(localized: "\(count) · 마지막 \(last.formatted(date: .abbreviated, time: .shortened))")
    }
}
