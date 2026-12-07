import StoreKit
import SwiftUI

struct ClipRootView: View {
    @Environment(UploadModel.self) private var model
    /// 다 보낸 뒤 앱을 권한다 — 앱으로 이 앨범에 참여하면 모두의 사진이 내 사진 앱에도 모인다.
    @State private var isOfferingApp = false

    var body: some View {
        NavigationStack {
            Group {
                switch model.phase {
                case .waitingForInvocation(let linkHadNoEvent):
                    ScanGuideView(linkHadNoEvent: linkHadNoEvent)
                case .ready:
                    UploadView()
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .onChange(of: model.doneCount) { _, done in
            if done > 0, !model.isUploading { isOfferingApp = true }
        }
        .appStoreOverlay(isPresented: $isOfferingApp) {
            SKOverlay.AppClipConfiguration(position: .bottom)
        }
    }
}

/// Shown until the clip has a host to send to. Explains where the QR comes from rather than
/// reporting an error, because a guest who opened the clip some other way only needs to scan.
private struct ScanGuideView: View {
    let linkHadNoEvent: Bool
    /// 새 디자인(`design.new`). App Clip 에는 스위치를 켤 자리가 없어, 앱에서 모두에게 낼 때 함께 켠다.
    private let newDesign = UserDefaults.standard.bool(forKey: "leeo.preview.design.new")

    var body: some View {
        if newDesign { notice } else { legacy }
    }

    /// 행사장 안내판처럼: 누가 세웠는지(앱 이름), 할 일 한 줄, 차례 세 줄.
    private var notice: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(ClipText.appName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("호스트의 QR을 찍어 주세요")
                        .font(.title2.bold())
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
            }
            Section {
                noticeStep(1, "받는 사람이 보내죠 앱에서 이벤트를 열면 QR이 나와요.")
                noticeStep(2, "이 iPhone의 카메라 앱으로 그 QR을 찍어요.")
                noticeStep(3, "사진을 고르면 원본 그대로 받는 사람의 사진 앱에 들어가요.")
            }
            if linkHadNoEvent {
                Section {
                    Label("이 링크에는 이벤트 정보가 없어요. 받는 사람 화면에 지금 떠 있는 QR을 찍어 주세요.", systemImage: "info.circle")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func noticeStep(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(number, format: .number)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Text(text)
        }
    }

    // MARK: 지금 화면 (새 디자인을 모두에게 내는 배포에서 지운다)

    private var legacy: some View {
        ScrollView {
            VStack(spacing: 28) {
                VStack(spacing: 12) {
                    Image(systemName: "qrcode.viewfinder")
                        .font(.system(size: 64))
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                    Text("호스트의 QR을 찍어 주세요")
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                }

                VStack(alignment: .leading, spacing: 16) {
                    step(1, "받는 사람이 보내죠 앱에서 이벤트를 열면 QR이 나와요.")
                    step(2, "이 iPhone의 카메라 앱으로 그 QR을 찍어요.")
                    step(3, "사진을 고르면 원본 그대로 받는 사람의 사진 앱에 들어가요.")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                if linkHadNoEvent {
                    Label("이 링크에는 이벤트 정보가 없어요. 받는 사람 화면에 지금 떠 있는 QR을 찍어 주세요.", systemImage: "info.circle")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(24)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(number, format: .number)
                .font(.headline)
                .frame(width: 28, height: 28)
                .background(.tint.opacity(0.15), in: Circle())
                .accessibilityHidden(true)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
