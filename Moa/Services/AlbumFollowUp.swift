import Foundation
import UserNotifications
import WidgetKit

/// 행사 다음 날 아침: 도착한 사진을 사진첩에 담으라고 한 번 알린다.
/// 사진이 또 오면 그 다음 날로 미루고, 다 담았거나 앨범을 지우면 거둔다.
enum AlbumFollowUp {
    static func fireDate(after arrival: Date, calendar: Calendar = .current) -> Date? {
        calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: arrival))
            .flatMap { calendar.date(bySettingHour: 10, minute: 0, second: 0, of: $0) }
    }

    private static func id(_ eventID: String) -> String { "followup.\(eventID)" }

    static func schedule(eventID: String, name: String, arrival: Date = .now) {
        guard let date = fireDate(after: arrival) else { return }
        let content = UNMutableNotificationContent()
        content.title = name
        content.body = String(localized: "어제 도착한 사진이 기다리고 있어요. 살펴보고 사진첩에 담아 주세요",
                              comment: "Notification at 10 AM the day after photos arrived, if they are still waiting to be put in Photos")
        content.sound = .default
        content.threadIdentifier = eventID
        content.userInfo = [RemoteRefresh.eventIDKey: eventID]
        let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: id(eventID), content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
    }

    static func cancel(eventID: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id(eventID)])
    }
}

extension EventStore {
    /// 가장 새로 만든 앨범의 QR 을 사흘 동안 위젯에 건다.
    func refreshInviteWidget(now: Date = .now) {
        let event = events.filter { $0.inviteKey != nil }.max { $0.createdAt < $1.createdAt }
        let until = event.flatMap { Calendar.current.date(byAdding: .day, value: InviteShelf.daysShown, to: $0.createdAt) }
        if let event, let until, until > now {
            InviteShelf.save(InviteShelf(eventID: event.id, name: event.name, until: until),
                             qr: QRCodeRenderer.image(for: feedInvitation(for: event).url.absoluteString, moduleSize: 6))
        } else {
            InviteShelf.save(nil, qr: nil)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: "InviteWidget")
    }
}
