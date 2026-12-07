import AppIntents
import SwiftUI
import LeeoKit

struct EventListView: View {
    @Environment(EventStore.self) private var store
    @State private var isCreating = false
    @State private var isJoining = false
    /// 카메라로 찍어 온, 아직 들어가지 않은 앨범
    @State private var scanned: DirectInvitation?
    /// Siri 로 들어온 새 모으기 (→ EventIntents.swift)
    @Bindable private var eventRouter = EventRouter.shared
    @State private var path: [String] = []
    @State private var isShowingOnboarding = false
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    var body: some View {
        // 아이폰 듀오를 펴면 왼쪽(세로면 아래)은 이벤트 목록 · QR, 오른쪽(위)은 그 이벤트에 받은 사진이다.
        // 접혀 있거나 보통 아이폰이면 목록만 그린다. 지금 화면 그대로다.
        FoldSplitView {
            list
        } result: {
            FoldEventPhotos(eventID: path.last ?? store.events.first?.id)
                .environment(\.foldLayout, .single)
        }
    }

    private func openToAddPhotos(_ eventID: String) {
        eventRouter.addPhotosEventID = eventID
        path = [eventID]
    }

    private var list: some View {
        NavigationStack(path: $path) {
            Group {
                if store.events.isEmpty {
                    ContentUnavailableView {
                        Label("아직 공유 앨범이 없어요", systemImage: "rectangle.stack.badge.person.crop")
                    } actions: {
                        Button("앨범 만들기") { isCreating = true }
                            .buttonStyle(.borderedProminent)
                            .foregroundStyle(Color("OnLagoon"))
                        // 초대받은 사람으로 설치했을 때
                        Button("받은 앨범에 참여") { isJoining = true }
                            .buttonStyle(.bordered)
                    }
                } else {
                    List {
                        // 이벤트를 마치고 목록으로 돌아온 자리. 모은 사진이 숫자로 보일 때만, 드물게 응원을 부탁한다.
                        LeeoTipAskSlot<MoaSpec>(tipJar: MoaSpec.tipJar,
                                                reached: MoaTipMoments.reached(photos: store.events.reduce(0) { $0 + $1.receivedCount }))
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                        ForEach(store.events) { event in
                            NavigationLink(value: event.id) {
                                EventRow(event: event)
                            }
                        }
                        .onDelete { store.delete(at: $0) }
                    }
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: String.self) { id in
                EventDetailView(eventID: id)
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button {
                        isShowingOnboarding = true
                    } label: {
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
                }
                // 앨범이 없을 때는 가운데 두 단추가 같은 일을 한다. 입구를 두 벌 세우지 않는다.
                if !store.events.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        // 다른 사람의 앨범 QR 을 찍거나 링크를 붙여 넣어 들어간다 (→ JoinAlbumView)
                        Button {
                            isJoining = true
                        } label: {
                            Image(systemName: "qrcode.viewfinder")
                        }
                        .accessibilityLabel("앨범 참여")
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            isCreating = true
                            // Siri 가 '사진 모으기 시작'을 배우게 한다
                            IntentDonationManager.shared.donate(intent: NewEventIntent())
                        } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("앨범 만들기")
                    }
                }
            }
            .onChange(of: eventRouter.createRequest, initial: true) { _, request in
                if request > 0 { isCreating = true }
            }
            // Siri · Spotlight 에서 고른 이벤트로 넘어간다
            .onChange(of: eventRouter.openEventID, initial: true) { _, id in
                guard let id else { return }
                path = [id]
                eventRouter.openEventID = nil
            }
            .sheet(isPresented: $isCreating) {
                CreateEventView()
            }
            .sheet(isPresented: $isJoining) {
                JoinAlbumView { id in path = [id] }
            }
            // 카메라로 찍은 앨범 QR: 이미 멤버면 바로, 아니면 참여를 확인한 뒤 사진 보내기까지 연다.
            .onChange(of: eventRouter.scannedInvitation, initial: true) { _, invitation in
                guard let invitation else { return }
                eventRouter.scannedInvitation = nil
                if store.event(id: invitation.eventID) != nil {
                    openToAddPhotos(invitation.eventID)
                } else {
                    scanned = invitation
                }
            }
            .sheet(item: $scanned) { invitation in
                JoinAlbumView(invitation: invitation) { id in openToAddPhotos(id) }
            }
            .fullScreenCover(isPresented: $isShowingOnboarding) {
                OnboardingView()
                    .coverConfined()
            }
            .onAppear {
                guard !hasSeenOnboarding else { return }
                hasSeenOnboarding = true
                isShowingOnboarding = true
            }
            #if DEBUG
            // `-moa-auto-event` opens a receiving event straight away, so the flow can be
            // exercised from the console without tapping through the UI.
            .task {
                let arguments = ProcessInfo.processInfo.arguments
                if arguments.contains("-moa-screenshots"), store.events.isEmpty {
                    let event = await store.seedForScreenshots()
                    if arguments.contains("-moa-open-first"), let event { path = [event.id] }
                    return
                }
                if arguments.contains("-moa-open-first"), let event = store.events.first, path.isEmpty {
                    path = [event.id]
                    return
                }
                guard ProcessInfo.processInfo.arguments.contains("-moa-auto-event"), path.isEmpty else { return }
                NSLog("[moa] auto-event starting")
                var event = store.events.first
                if event == nil {
                    do {
                        event = try await store.createEvent(name: "디버그 이벤트")
                    } catch {
                        NSLog("[moa] auto-event create failed: \(error)")
                    }
                }
                if let event { path = [event.id] }
            }
            #endif
        }
    }
}

/// 받은 사진이 이만큼 모였을 때 응원을 부탁한다. 큰 것부터.
enum MoaTipMoments {
    static let photos = [1000, 300, 100]

    static func reached(photos total: Int) -> [LeeoTipMoment] {
        photos.filter { total >= $0 }.map { threshold in
            LeeoTipMoment(id: "photos.\(threshold)",
                          message: String(localized: "지금까지 사진 \(total)장을 모았어요",
                                          comment: "Tip ask card: total photos received across all events"))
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

private struct EventRow: View {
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
        let members = Set((event.members ?? []) + (event.uploaders ?? [:]).values).count
        let count = String(localized: "멤버 \(members)명 · 사진 \(event.receivedCount)개")
        guard let last = event.lastReceivedAt else { return count }
        return String(localized: "\(count) · 마지막 \(last.formatted(date: .abbreviated, time: .shortened))")
    }
}
