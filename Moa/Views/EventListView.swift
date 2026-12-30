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
    /// 설정은 시트로 연다. 앨범 목록 길(path) 위로 밀면 설정 안에서 또 밀 때(피드백 보내기) 길이 통째로 비워져
    /// 첫 화면으로 돌아갔다(QA 12-16).
    @State private var isShowingSettings = false
    @State private var isShowingOnboardingFromSettings = false
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    /// 설정 ▸ 앞으로 만들 기능 ▸ 새 디자인 미리 써 보기. 켜면 접수 봉투처럼 이름과 장수만 적힌 목록이다.
    /// 위 막대는 어느 쪽이든 단추 셋(설정 · 참여 · 만들기)이다.
    @AppStorage(LeeoPreview.key("design.new")) private var newDesign = false

    var body: some View {
        // 아이폰 듀오를 펴면 왼쪽(세로면 아래)은 이벤트 목록 · QR, 오른쪽(위)은 그 이벤트에 받은 사진이다.
        // 접혀 있거나 보통 아이폰이면 목록만 그린다. 지금 화면 그대로다.
        FoldSplitView {
            list
        } result: {
            FoldEventPhotos(eventID: path.last ?? store.events.first?.id)
                .environment(\.foldLayout, .single)
        }
        // 사진첩에 담은 직후 한 번 — 만족하면 App Store 리뷰, 아쉬우면 의견 보내기로 (→ PendingPhotosView.save)
        .leeoReviewGate(MoaSpec.self, isPresented: $eventRouter.asksForReview)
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
                        // 새 디자인의 첫 화면은 아무것도 부탁하지 않는다. 응원은 설정 안에 있다.
                        if !newDesign {
                            LeeoTipAskSlot<MoaSpec>(tipJar: MoaSpec.tipJar,
                                                    reached: MoaTipMoments.reached(photos: store.events.reduce(0) { $0 + $1.receivedCount }))
                                .listRowInsets(EdgeInsets())
                                .listRowBackground(Color.clear)
                        }
                        ForEach(store.events) { event in
                            NavigationLink(value: event.id) {
                                if newDesign {
                                    EventRow(event: event)
                                } else {
                                    LegacyEventRow(event: event)
                                }
                            }
                        }
                        .onDelete { store.delete(at: $0) }
                    }
                }
            }
            // 피사계 심도: 설정 · 앨범 만들기 · 참여 시트가 뜬 동안 목록이 뒤로 물러난다.
            .leeoDepth(isShowingSettings || isCreating || isJoining || scanned != nil)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: String.self) { id in
                EventDetailView(eventID: id)
            }
            .toolbar {
                // 앱 소개 · 소개하기 · 응원 · 백업은 설정 한 곳에 있다 (→ MoaSettingsView). 위 막대에 따로 늘어놓으면
                // 실기기에서 자리가 모자라 단추 전부가 '…' 안으로 접히고, 앨범 만들기(+)가 보이지 않는다.
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        isShowingSettings = true
                    } label: {
                        Label("설정", systemImage: "gearshape")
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
                        .accessibilityInputLabels([Text("앨범 참여"), Text(verbatim: "QR")])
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
                        .accessibilityInputLabels([Text("앨범 만들기"), Text("새 앨범")])
                    }
                }
            }
            // Siri · Spotlight 에서 고른 이벤트로 넘어간다
            .onChange(of: eventRouter.openEventID, initial: true) { _, id in
                guard let id else { return }
                path = [id]
                eventRouter.openEventID = nil
            }
            .sheet(isPresented: $isShowingSettings) {
                NavigationStack {
                    // 앱 소개는 설정 위에 띄운다. 닫으면 설정으로 돌아온다.
                    MoaSettingsView { isShowingOnboardingFromSettings = true }
                    .fullScreenCover(isPresented: $isShowingOnboardingFromSettings) {
                        OnboardingView()
                            .coverConfined()
                    }
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("완료") { isShowingSettings = false }
                        }
                    }
                }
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

/// 접수 봉투에 적는 두 줄: 앨범 이름, 그리고 몇 명이 몇 장을 모았는지.
private struct EventRow: View {
    let event: HostedEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(event.name)
            Text("멤버 \(event.memberCount)명 · 사진 \(event.receivedCount)개")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .leeoRolling([event.memberCount, event.receivedCount])
            WaitingCount(event: event)
        }
    }
}

/// 도착했지만 아직 사진첩에 담지 않은 것. `receivedCount` 는 담은 것만 세므로, 이 줄이 없으면
/// 방금 받은 사진이 목록에서는 0개로 보인다.
struct WaitingCount: View {
    let event: HostedEvent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let waiting = event.pending?.count, waiting > 0 {
            Text("확인할 사진 \(waiting)개")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.tint)
                // 앨범을 열어 두지 않아도 사진이 들어오는 대로 숫자가 바뀐다.
                .contentTransition(.numericText(value: Double(waiting)))
                .animation(reduceMotion ? nil : .default, value: waiting)
        }
    }
}

extension HostedEvent {
    /// 피드가 알려 준 멤버와, 이 iPhone 으로 바로 보낸 사람을 합친 수.
    var memberCount: Int {
        Set((members ?? []) + (uploaders ?? [:]).values).count
    }
}
