//
//  새 디자인을 모두에게 내는 배포에서 이 파일을 지운다.
//
//  디자인을 바꾸기 전의 앨범 목록 조각: 세 가지를 적은 줄.
//  설정 ▸ 앞으로 만들 기능 ▸ 새 디자인 미리 써 보기(`design.new`)를 켜지 않았을 때 보인다.
//

import SwiftUI
import LeeoKit

struct LegacyEventRow: View {
    let event: HostedEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(event.name)
                .font(.headline)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            WaitingCount(event: event)
        }
        .padding(.vertical, 2)
    }

    private var subtitle: String {
        let count = String(localized: "멤버 \(event.memberCount)명 · 사진 \(event.receivedCount)개")
        guard let last = event.lastReceivedAt else { return count }
        return String(localized: "\(count) · 마지막 \(last.formatted(date: .abbreviated, time: .shortened))")
    }
}
