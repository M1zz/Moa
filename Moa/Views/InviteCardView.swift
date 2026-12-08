import SwiftUI
import UIKit

/// 초대 카드: 앨범 이름, 사진을 보내 달라는 한마디, QR. 그림 한 장이라 단톡방이나 메시지에 그대로 보낸다.
///
/// 보내는 그림이 받는 사람 화면에서 늘 같아야 하므로 색 · 글자 크기는 기기 설정을 따르지 않는다.
struct InviteCard: View {
    let albumName: String
    let message: String
    let qr: UIImage?

    private static let lagoon = Color(red: 0x14 / 255, green: 0x60 / 255, blue: 0x6E / 255)

    var body: some View {
        VStack(spacing: 18) {
            Text(albumName)
                .font(.title.bold())
                .lineLimit(2)
                .minimumScaleFactor(0.7)

            Text(message)
                .font(.body)
                .lineLimit(6)
                .minimumScaleFactor(0.7)

            if let qr {
                Image(uiImage: qr)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 220, height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            VStack(spacing: 6) {
                Text("카메라로 QR을 찍으면 바로 보낼 수 있어요")
                    .font(.footnote)
                Text(Self.appName)
                    .font(.footnote.bold())
                    .opacity(0.7)
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.white)
        .padding(.horizontal, 28)
        .padding(.vertical, 32)
        .frame(width: 340)
        .background(Self.lagoon)
        .dynamicTypeSize(.large)
        .accessibilityElement(children: .combine)
    }

    private static var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "SendMe"
    }
}

/// 초대 카드를 보고, 한마디를 고치고, 보낸다. 한마디를 비워 두면 기본 문구가 들어간다.
struct InviteCardSheet: View {
    let event: HostedEvent
    let invitation: DirectInvitation

    @Environment(EventStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var custom: String
    @State private var sharing: ShareItems?

    init(event: HostedEvent, invitation: DirectInvitation) {
        self.event = event
        self.invitation = invitation
        _custom = State(initialValue: event.inviteMessage ?? "")
    }

    private var defaultMessage: String {
        String(localized: "여기에 사진을 모으고 있어요. 찍은 사진을 보내 주세요!")
    }

    private var message: String {
        let trimmed = custom.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? defaultMessage : trimmed
    }

    private var card: InviteCard {
        InviteCard(albumName: event.name, message: message,
                   qr: QRCodeRenderer.image(for: invitation.url.absoluteString))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    card
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("함께 보낼 말")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        TextField("함께 보낼 말", text: $custom, prompt: Text(defaultMessage), axis: .vertical)
                            .lineLimit(2...5)
                            .textFieldStyle(.roundedBorder)
                    }
                    .frame(maxWidth: 340)

                    VStack(spacing: 12) {
                        Button {
                            share()
                        } label: {
                            Label("초대 카드 보내기", systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .foregroundStyle(Color("OnLagoon"))
                        .controlSize(.large)

                        ShareLink(item: invitation.url,
                                  subject: Text(event.name),
                                  message: Text(message)) {
                            Label("초대 링크 보내기", systemImage: "link")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }
                    .frame(maxWidth: 340)
                }
                .padding()
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("초대 카드")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Label("닫기", systemImage: "xmark") }
                }
            }
        }
        .sheet(item: $sharing) { ActivitySheet(items: $0.items) }
        // 고친 한마디는 이 앨범에 남겨, 다음에 열어도 그대로다.
        .onDisappear {
            let trimmed = custom.trimmingCharacters(in: .whitespacesAndNewlines)
            store.setInviteMessage(trimmed.isEmpty ? nil : trimmed, for: event.id)
        }
    }

    /// 카드 그림에 한마디와 링크를 글로도 붙인다. 그림을 받은 사람이 QR을 못 찍어도 링크를 누르면 된다.
    private func share() {
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        guard let image = renderer.uiImage else { return }
        sharing = ShareItems(items: [image, "\(message)\n\(invitation.url.absoluteString)"])
    }
}

private struct ShareItems: Identifiable {
    let id = UUID()
    let items: [Any]
}

/// 그림과 글을 함께 보내려면 `ShareLink` 로는 안 되어(한 가지 종류만 받는다) 공유 시트를 직접 띄운다.
private struct ActivitySheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
