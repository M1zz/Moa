//
//  EventIntents.swift
//  Moa
//
//  "보내죠 사진 모으기 시작" — 이름을 묻고 앱을 열지 않고 새 앨범을 만들어 돌려준다(→ '앨범 링크 가져오기'로 이어 보낸다).
//  "보내죠 <앨범> 사진 몇 장 왔어" — 앱을 열지 않고 들어온 사진 수를 말하고 숫자(Int)로 돌려준다.
//  "보내죠 <앨범> QR 보여줘" — 그 앨범의 QR 화면을 연다(게스트가 비춰야 하니 화면이 필요하다).
//  단축어 '앨범 링크 가져오기' — 초대 링크(URL)를 돌려준다. 링크를 가진 사람이 곧 멤버라 잠긴 폰에서는 내주지 않는다.
//
//  만든 이벤트는 Spotlight 에 싣는다(iOS 18+). Siri · Spotlight 에서 누르면 그 이벤트가 열린다.
//

import AppIntents
import CoreSpotlight
import Foundation

@MainActor @Observable
final class EventRouter {
    static let shared = EventRouter()
    /// 열어 달라는 이벤트. 목록 화면이 그 이벤트로 넘어가고 비운다.
    var openEventID: String?
    /// 카메라로 찍은 앨범 QR. 앱이 깔려 있으면 iOS 가 App Clip 대신 앱을 이 링크로 연다.
    /// 목록 화면이 그 앨범에 들어가(이미 멤버면 바로) 사진 보내기를 연다.
    var scannedInvitation: DirectInvitation?
    /// 열리자마자 사진 보내기를 띄울 앨범. 그 앨범 화면이 띄우고 비운다.
    var addPhotosEventID: String?
    /// 받은 사진을 사진첩에 담은 직후, 만족도("즐겁게 쓰고 계신가요?")를 물을 때. 목록 화면이 띄운다.
    var asksForReview = false

    func open(_ url: URL) {
        // 초대 QR 위젯 (→ InviteShelf.openURL)
        if url.scheme == "moa", url.host == "album" {
            openEventID = url.lastPathComponent
            return
        }
        guard let invitation = DirectInvitation(url: url) else { return }
        scannedInvitation = invitation
    }
}

/// "보내죠로 사진 모으기 시작" — 이름을 묻고 앱을 열지 않고 앨범을 만들어 돌려준다.
/// 단축어에서 '앨범 링크 가져오기'로 이으면 링크까지 바로 보낼 수 있다. 만들기는 새 앨범 화면과 같은 길(EventStore.createEvent)이다.
struct NewEventIntent: AppIntent {
    static let title = LocalizedStringResource("사진 모으기 시작", comment: "Siri: start collecting photos for a new event")
    static let description = IntentDescription(
        LocalizedStringResource("이름을 받아 새 공유 앨범을 만들고 돌려줍니다. 링크는 ‘앨범 링크 가져오기’로 이어서 보내세요.", comment: "Siri: new event description")
    )

    @Parameter(title: LocalizedStringResource("앨범 이름"),
               requestValueDialog: IntentDialog(LocalizedStringResource("앨범 이름을 뭐라고 할까요?", comment: "Siri: asks the name of the new album")))
    var name: String

    @Dependency private var store: EventStore

    init() {}

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$name) 앨범 만들기")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<EventEntity> & ProvidesDialog {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw EventIntentError.emptyName }
        // 사진 앱에 앨범을 따로 만들지는 새 앨범 화면에서 마지막으로 고른 대로 따른다.
        let makesAlbum = UserDefaults.standard.object(forKey: "createEvent.makesAlbum") as? Bool ?? true
        let event = try await store.createEvent(name: trimmed, makesAlbum: makesAlbum)
        return .result(value: EventEntity(event),
                       dialog: IntentDialog(LocalizedStringResource("‘\(event.name)’ 앨범을 만들었어요. 링크를 받은 사람은 누구나 사진을 보낼 수 있어요.",
                                                                    comment: "Siri: new album created. Argument is the album name")))
    }
}

// MARK: - 이벤트

struct EventEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("사진 모으기 이벤트", comment: "Siri/Spotlight: one photo-collecting event the user created")
    )
    static let defaultQuery = EventQuery()

    let id: String
    let name: String
    let createdAt: Date

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(createdAt.formatted(date: .long, time: .omitted))")
    }

    init(_ event: HostedEvent) {
        id = event.id
        name = event.name
        createdAt = event.createdAt
    }
}

@available(iOS 18.0, *)
extension EventEntity: IndexedEntity {}

struct EventQuery: EntityStringQuery {
    @Dependency private var store: EventStore

    func entities(for identifiers: [String]) async throws -> [EventEntity] {
        let wanted = Set(identifiers)
        return await store.events.filter { wanted.contains($0.id) }.map(EventEntity.init)
    }

    func entities(matching string: String) async throws -> [EventEntity] {
        await store.events
            .filter { $0.name.range(of: string, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
            .map(EventEntity.init)
    }

    func suggestedEntities() async throws -> [EventEntity] {
        await store.events.map(EventEntity.init)
    }
}

/// 이벤트를 연다. Spotlight · Siri 결과를 누르면 여기로 온다.
struct OpenEventIntent: OpenIntent {
    static let title = LocalizedStringResource("이벤트 열기", comment: "Siri/Spotlight: open a photo-collecting event")
    static let description = IntentDescription(
        LocalizedStringResource("이벤트의 QR 과 받은 사진을 엽니다.", comment: "Siri: open event description")
    )

    @Parameter(title: LocalizedStringResource("사진 모으기 이벤트", comment: "Siri/Spotlight: one photo-collecting event the user created"),
               description: LocalizedStringResource("열어 볼 이벤트", comment: "Siri: event parameter description"))
    var target: EventEntity

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        EventRouter.shared.openEventID = target.id
        return .result()
    }
}

// MARK: - 사진 수 · 링크

enum EventIntentError: Error, CustomLocalizedStringResourceConvertible {
    case noEvent
    case emptyName

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .noEvent: LocalizedStringResource("아직 앨범이 없어요.", comment: "Siri: the user has no photo-collecting album yet")
        case .emptyName: LocalizedStringResource("앨범 이름이 비어 있어요.", comment: "Siri: the spoken album name is empty")
        }
    }
}

extension EventStore {
    /// 고른 앨범, 고르지 않았으면 가장 최근 앨범(목록 맨 앞). 고른 것이 그새 지워졌으면 다른 앨범으로 바꾸지 않는다.
    func event(_ chosen: EventEntity?) throws -> HostedEvent {
        let found = chosen.map { event(id: $0.id) } ?? events.first
        guard let found else { throw EventIntentError.noEvent }
        return found
    }

    /// 화면 없이 내주는 초대 링크. 참여한 앨범은 받은 링크, 내가 만든 앨범은 피드로 닿는 링크다
    /// (근처 직접 전송 주소는 앨범 화면이 열려 받는 중일 때만 생긴다 — EventDetailView 와 같은 규칙).
    func feedInvitation(for event: HostedEvent) -> DirectInvitation {
        if let joined = event.joinedInvitation { return joined }
        return DirectInvitation(host: "-", port: event.invitePort ?? 0,
                                key: inviteKey(for: event.id) ?? "", name: event.name, eventID: event.id)
    }
}

/// "보내죠 <앨범> 사진 몇 장 왔어" — 앨범에 들어온 사진 수.
struct PhotoCountIntent: AppIntent {
    static let title = LocalizedStringResource("들어온 사진 수", comment: "Siri: how many photos came into an album")
    static let description = IntentDescription(
        LocalizedStringResource("앨범에 들어온 사진이 몇 장인지 알려 줍니다. 고르지 않으면 가장 최근 앨범입니다.", comment: "Siri: photo count description")
    )

    @Parameter(title: LocalizedStringResource("앨범", comment: "Siri: album parameter"),
               description: LocalizedStringResource("비워 두면 가장 최근 앨범", comment: "Siri: album parameter description, empty means latest"))
    var event: EventEntity?

    @Dependency private var store: EventStore

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$event)에 들어온 사진 수")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        let album = try store.event(event)
        let waiting = album.pending?.count ?? 0
        let dialog = waiting > 0
            ? IntentDialog(LocalizedStringResource("‘\(album.name)’에 들어온 사진: \(album.receivedCount)장. 확인을 기다리는 사진: \(waiting)장.",
                                                   comment: "Siri: photo count with photos waiting for review. Arguments: album name, count, waiting count"))
            : IntentDialog(LocalizedStringResource("‘\(album.name)’에 들어온 사진: \(album.receivedCount)장.",
                                                   comment: "Siri: photo count. Arguments: album name, count"))
        return .result(value: album.receivedCount, dialog: dialog)
    }
}

/// 앨범 초대 링크를 돌려준다. 메시지 · 메일로 이어 보내라고.
struct GetEventLinkIntent: AppIntent {
    static let title = LocalizedStringResource("앨범 링크 가져오기", comment: "Siri: get the invite link of an album")
    static let description = IntentDescription(
        LocalizedStringResource("앨범의 초대 링크를 가져옵니다. 링크를 연 사람은 누구나 사진을 보내고 받을 수 있어요.", comment: "Siri: get link description")
    )
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    @Parameter(title: LocalizedStringResource("앨범", comment: "Siri: album parameter"),
               description: LocalizedStringResource("비워 두면 가장 최근 앨범", comment: "Siri: album parameter description, empty means latest"))
    var event: EventEntity?

    @Dependency private var store: EventStore

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$event) 링크 가져오기")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<URL> & ProvidesDialog {
        let album = try store.event(event)
        return .result(value: store.feedInvitation(for: album).url,
                       dialog: IntentDialog(LocalizedStringResource("‘\(album.name)’ 초대 링크예요.", comment: "Siri: here is the invite link. Argument is the album name")))
    }
}

extension EventStore {
    /// Spotlight 에 싣는 이벤트를 지금 것에 맞춘다. 앱을 열 때와 뒤로 보낼 때 부른다.
    func reindex() async {
        guard #available(iOS 18.0, *) else { return }
        let index = CSSearchableIndex.default()
        try? await index.deleteAppEntities(ofType: EventEntity.self)
        try? await index.indexAppEntities(events.map(EventEntity.init))
    }
}

// MARK: - Siri 문구

struct MoaShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: NewEventIntent(),
            phrases: ["Collect photos from everyone with \(.applicationName)", "Start collecting photos with \(.applicationName)", "New photo drop in \(.applicationName)"],
            shortTitle: "Collect Photos",
            systemImageName: "photo.stack"
        )
        AppShortcut(
            intent: PhotoCountIntent(),
            phrases: [
                "How many photos have come in on \(.applicationName)",
                "How many photos came in to \(\.$event) in \(.applicationName)",
                "How many photos in \(.applicationName)",
                "Check new photos in \(.applicationName)"
            ],
            shortTitle: "Photo Count",
            systemImageName: "number"
        )
        AppShortcut(
            intent: OpenEventIntent(),
            phrases: [
                "Open my QR code in \(.applicationName)",
                "Show the \(\.$target) QR in \(.applicationName)",
                "Show the QR code in \(.applicationName)"
            ],
            shortTitle: "Show QR",
            systemImageName: "qrcode"
        )
    }
}
