import OSLog
import SwiftUI
import LeeoKit

/// One shared album: who is in it, how to bring more people in, and every member's photos.
///
/// Anyone who scans the QR or opens the link is a member, so there is nobody to add by hand.
/// On the iPhone that made the album, this screen also receives straight from guests nearby.
struct EventDetailView: View {
    @Environment(EventStore.self) private var store
    let eventID: String

    @State private var receiver = DirectReceiver()
    @State private var gallery = AlbumGallery()
    @State private var remoteMessage: String?
    @State private var isAdding = false
    @State private var isInviting = false
    /// 아이폰 듀오를 펴면 받은 사진은 옆 판(`FoldEventPhotos`)에 서므로 여기서는 그리지 않는다.
    @Environment(\.foldLayout) private var fold
    @Environment(\.isWidePadPanes) private var widePad
    @Environment(\.scenePhase) private var scenePhase
    /// 설정 ▸ 앞으로 만들 기능 ▸ 새 디자인 미리 써 보기. 켜면 이 화면이 행사장 QR 안내판처럼 선다:
    /// 큰 QR 과 한 줄, 그 아래 받은 사진. 초대 카드는 위 막대의 공유로, 사진 보내기는 아래 막대로 간다.
    @AppStorage(LeeoPreview.key("design.new")) private var newDesign = false

    var body: some View {
        if let event = store.event(id: eventID) {
            content(for: event)
                .task(id: event.id) {
                    receiver.onReceive = { [store] item in
                        store.addPending([item], eventID: eventID)
                    }
                    receiver.onShared = { [store] record in
                        store.markSynced(record, eventID: eventID)
                    }
                    gallery.start(albumIdentifier: event.albumIdentifier, assetIDs: event.receivedAssetIDs)
                    if !event.isJoined { await startReceiving(event) }
                    // 앱을 닫은 뒤 멤버들이 보탠 사진을 가져와 알려 줄 수 있게 (→ RemoteRefresh)
                    await RemoteRefresh.askForNotifications()
                    await pollRemote(event: event)
                }
                .onChange(of: receiver.state) { _, state in
                    if case let .listening(invitation, _) = state {
                        store.rememberPort(invitation.port, for: eventID)
                    }
                }
                // 뒤로 갔다 오면 iOS 가 듣기를 끊어 둘 수 있다. 같은 키 · 포트로 다시 열어 QR 이 그대로다.
                .onChange(of: scenePhase) { _, phase in
                    guard phase == .active, case .failed = receiver.state else { return }
                    receiver.stop()
                    Task { await startReceiving(event) }
                }
                .onChange(of: event.receivedAssetIDs) { _, ids in gallery.update(assetIDs: ids) }
                .onAppear { UIApplication.shared.isIdleTimerDisabled = !event.isJoined }
                #if DEBUG
                // `-moa-open-invite`: 초대 카드를 바로 띄운다 (확인 · 스크린샷용).
                .onAppear {
                    if ProcessInfo.processInfo.arguments.contains("-moa-open-invite") { isInviting = true }
                }
                #endif
                // 앨범 QR 을 찍어 들어왔으면 보낼 사진부터 고르게 한다.
                .onChange(of: EventRouter.shared.addPhotosEventID, initial: true) { _, id in
                    guard id == eventID else { return }
                    EventRouter.shared.addPhotosEventID = nil
                    isAdding = true
                }
                .onDisappear {
                    receiver.stop()
                    gallery.stop()
                    UIApplication.shared.isIdleTimerDisabled = false
                }
                .sheet(isPresented: $isAdding) {
                    AddPhotosSheet(event: event, invitation: invitation(for: event))
                }
                .sheet(isPresented: $isInviting) {
                    InviteCardSheet(event: event, invitation: invitation(for: event))
                }
        } else {
            ContentUnavailableView("앨범을 찾을 수 없어요", systemImage: "questionmark.circle")
        }
    }

    private func startReceiving(_ event: HostedEvent) async {
        guard let key = store.inviteKey(for: event.id) else { return }
        await receiver.start(
            name: event.name,
            eventID: event.id,
            key: key,
            preferredPort: event.invitePort
        )
    }

    private var isListening: Bool {
        if case .listening = receiver.state { return true }
        return false
    }

    /// The album's link. On the iPhone that made it, the receiver's current address; until it
    /// is listening, one without a reachable address still works through the feed.
    private func invitation(for event: HostedEvent) -> DirectInvitation {
        if event.joinedInvitation == nil, case let .listening(invitation, _) = receiver.state { return invitation }
        return store.feedInvitation(for: event)
    }

    private func content(for event: HostedEvent) -> some View {
        ScrollViewReader { proxy in
        ScrollView {
            if newDesign {
                sign(for: event)
            } else {
            VStack(spacing: 24) {
                // 받을 준비가 끝나면 QR 이 흐릿했다가 선명해진다.
                Group { invite(event: event) }
                    .animation(.easeOut(duration: 0.45), value: isListening)

                Button {
                    isAdding = true
                } label: {
                    Label("사진 보내기", systemImage: "plus.square.on.square")
                        .font(.headline)
                        .frame(maxWidth: 360)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(Color("OnLagoon"))
                .controlSize(.large)

                MembersView(names: members(of: event))

                status

                if !fold.isUnfolded {
                    Divider()

                    PendingPhotosView(event: event)

                    ReceivedPhotosView(assets: gallery.assets, uploaders: event.uploaders ?? [:], albumName: event.name,
                                       showsEmptyHint: (event.pending ?? []).isEmpty,
                                       onRemove: { await store.removePhoto($0, eventID: event.id) })
                        .id("photos")
                }
            }
            .padding()
            }
        }
        // 피사계 심도: 사진 보내기 · 초대 카드 시트가 뜬 동안 앨범 화면이 뒤로 물러난다.
        .leeoDepth(isAdding || isInviting)
        #if DEBUG
        // `-moa-scroll-to-photos`: shows the received grid, for the App Store screenshot.
        .onChange(of: gallery.assets.count) {
            guard ProcessInfo.processInfo.arguments.contains("-moa-scroll-to-photos") else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(300))
                proxy.scrollTo("photos", anchor: .top)
            }
        }
        #endif
        }
        .navigationTitle(event.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if newDesign {
                ToolbarItem(placement: .primaryAction) {
                    Button { isInviting = true } label: {
                        Label("초대 카드 보내기", systemImage: "square.and.arrow.up")
                    }
                }
                ToolbarItem(placement: .bottomBar) {
                    // 아래 막대는 그림만 남기므로 글자로 둔다. 무엇을 하는 단추인지 읽혀야 한다.
                    Button("사진 보내기") { isAdding = true }
                }
            }
        }
    }

    // MARK: 안내판 (새 디자인)

    /// 행사장 입구의 QR 안내판: QR 하나, 한 줄, 그리고 모인 것. 설명 글과 단추는 화면 안에 두지 않는다.
    private func sign(for event: HostedEvent) -> some View {
        VStack(spacing: 20) {
            Group { signCode(event: event) }
                .animation(.easeOut(duration: 0.45), value: isListening)

            let names = members(of: event)
            if !names.isEmpty {
                VStack(spacing: 12) {
                    Divider()
                    LabeledContent("멤버 \(names.count)명", value: names.joined(separator: ", "))
                    Divider()
                }
            }

            if receiver.failedCount > 0 || receiver.lastMessage != nil || remoteMessage != nil {
                statusLines
            }

            if !fold.isUnfolded {
                PendingPhotosView(event: event)

                // 비어 있으면 비어 있는 대로 둔다. 안내판이 이미 할 말을 했다.
                ReceivedPhotosView(assets: gallery.assets, uploaders: event.uploaders ?? [:], albumName: event.name,
                                   showsEmptyHint: false,
                                   onRemove: { await store.removePhoto($0, eventID: event.id) })
                    .id("photos")
            }
        }
        .padding()
    }

    @ViewBuilder
    private func signCode(event: HostedEvent) -> some View {
        if event.isJoined {
            signCard(invitation(for: event))
        } else {
            switch receiver.state {
            case .idle, .starting:
                ProgressView("받을 준비를 하는 중…")
                    .padding(.vertical, 60)
            case .failed(let message):
                ContentUnavailableView(
                    "받을 준비를 못 했어요",
                    systemImage: "wifi.exclamationmark",
                    description: Text(message)
                )
            case let .listening(invitation, _):
                signCard(invitation)
                    .transition(.leeoBlur)
            }
        }
    }

    private func signCard(_ invitation: DirectInvitation) -> some View {
        VStack(spacing: 16) {
            QRCodeView(image: QRCodeRenderer.image(for: invitation.url.absoluteString), flat: true)
                // 넓은 아이패드는 멀리서도 찍히게 크게
                .frame(maxWidth: widePad ? 440 : 280)
            Text("이 QR을 찍거나 링크를 연 사람은 바로 멤버가 돼요")
                .font(.headline)
                .multilineTextAlignment(.center)
        }
    }

    /// Everyone the feed has named, plus whoever sent straight to this iPhone.
    private func members(of event: HostedEvent) -> [String] {
        var names = event.members ?? []
        for name in Set((event.uploaders ?? [:]).values).sorted() where !names.contains(name) {
            names.append(name)
        }
        return names
    }

    // MARK: Invite

    @ViewBuilder
    private func invite(event: HostedEvent) -> some View {
        if event.isJoined {
            qrCard(invitation(for: event))
        } else {
            switch receiver.state {
            case .idle, .starting:
                ProgressView("받을 준비를 하는 중…")
                    .padding(.vertical, 60)
            case .failed(let message):
                ContentUnavailableView(
                    "받을 준비를 못 했어요",
                    systemImage: "wifi.exclamationmark",
                    description: Text(message)
                )
            case let .listening(invitation, interface):
                qrCard(invitation)
                    .transition(.leeoBlur)
                if let interface {
                    Text(UIDevice.current.userInterfaceIdiom == .pad
                         ? "같은 \(interface)에서 QR을 찍으면 이 iPad로 바로 와요"
                         : "같은 \(interface)에서 QR을 찍으면 이 iPhone으로 바로 와요")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    private func qrCard(_ invitation: DirectInvitation) -> some View {
        VStack(spacing: 12) {
            QRCodeView(image: QRCodeRenderer.image(for: invitation.url.absoluteString))
                // 넓은 아이패드는 행사장 안내판 — 멀리서도 찍히게 크게
                .frame(maxWidth: widePad ? 440 : 240)
            Text("이 QR을 찍거나 링크를 연 사람은 바로 멤버가 돼요")
                .font(.headline)
            // 카드(이름 · 한마디 · QR)로 보내거나 링크만 보내는 것은 그 화면에서 고른다 (→ InviteCardSheet)
            Button { isInviting = true } label: {
                Label("초대 카드 보내기", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.bordered)
        }
        .multilineTextAlignment(.center)
    }

    // MARK: Status

    /// 받은 개수는 바로 아래 격자 제목('받은 사진 N개')이 말한다. 여기에는 그 밖의 소식만 두고,
    /// 전할 것이 없으면 상자도 서지 않는다. 멤버들의 사진은 30초마다 확인하지만 새 사진은 격자에
    /// 바로 나타나므로, 방금 가져왔거나 실패했을 때만 한 줄을 띄운다.
    @ViewBuilder
    private var status: some View {
        let hasLocalNews = receiver.failedCount > 0 || receiver.lastMessage != nil
        if hasLocalNews || remoteMessage != nil {
            GroupBox { statusLines }
        }
    }

    private var statusLines: some View {
        VStack(alignment: .leading, spacing: 12) {
            if receiver.failedCount > 0 {
                LabeledContent("이번에 실패", value: String(localized: "\(receiver.failedCount)개"))
                    .leeoRolling(receiver.failedCount)
            }
            if let lastMessage = receiver.lastMessage {
                Text(lastMessage)
                    .foregroundStyle(.secondary)
            }
            if let remoteMessage {
                if receiver.failedCount > 0 || receiver.lastMessage != nil { Divider() }
                LabeledContent("멤버들이 보탠 사진", value: remoteMessage)
            }
        }
    }

    /// The other members' photos come through the feed. Check on open and every 30 seconds
    /// after that, so they land in the same album as everything else.
    private func pollRemote(event: HostedEvent) async {
        guard RemoteInbox.isConfigured else { return }
        while !Task.isCancelled {
            do {
                // nil: another pass (app launch, background refresh) is already on it.
                if let result = try await store.pullRemote(eventID: event.id) {
                    if !result.imported.isEmpty {
                        let count = result.imported.count
                        let received = String(localized: "\(count)개 가져왔어요")
                        remoteMessage = result.lastUploader.map {
                            result.isFromOnePerson ? "\($0) · \(received)"
                                : String(localized: "\($0) 님 외 \(count)개 가져왔어요")
                        } ?? received
                        gallery.reload()
                    } else if result.failed > 0 {
                        remoteMessage = String(localized: "\(result.failed)개 실패")
                    } else {
                        // 새로 온 것도 실패도 없으면 전할 소식이 없다.
                        remoteMessage = nil
                    }
                }
            } catch {
                remoteMessage = String(localized: "확인 실패")
                Log.remote.error("remote poll failed: \(String(describing: error), privacy: .public)")
            }
            try? await Task.sleep(for: .seconds(30))
        }
    }
}

/// Who is in the album, by the names they chose. Nothing to show until someone has a name:
/// the invite button right above already says how to get members.
private struct MembersView: View {
    let names: [String]

    var body: some View {
        if !names.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Label("멤버 \(names.count)명", systemImage: "person.2")
                    .font(.headline)
                    .leeoRolling(names.count)
                Text(names.joined(separator: ", "))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }
}

/// Adding my own photos: they go into the album's feed for every member, and into my album
/// here without a second copy.
private struct AddPhotosSheet: View {
    let event: HostedEvent
    let invitation: DirectInvitation

    @Environment(EventStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var model: UploadModel

    init(event: HostedEvent, invitation: DirectInvitation) {
        self.event = event
        self.invitation = invitation
        _model = State(initialValue: UploadModel(route: .member(isOwner: !event.isJoined)))
    }

    var body: some View {
        NavigationStack {
            UploadView()
                // 조명 변화: 고른 것을 모두 보냈으면 따뜻한 빛이 든다.
                .leeoWarmth(!model.items.isEmpty && model.doneCount == model.items.count)
                .environment(model)
                .navigationTitle("사진 보내기")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button { dismiss() } label: { Label("닫기", systemImage: "xmark") }
                    }
                }
        }
        // 보내는 중에 닫히지 않게
        .interactiveDismissDisabled(model.isUploading)
        .task {
            model.onSent = { [store, eventID = event.id] assetIdentifier, record in
                Task { await store.recordOwnAdd(eventID: eventID, assetIdentifier: assetIdentifier, record: record) }
            }
            model.handle(url: invitation.url)
        }
        .onDisappear { model.stop() }
    }
}
