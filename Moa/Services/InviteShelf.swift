import UIKit

/// 위젯에 거는 초대 QR. 앱이 앱 그룹에 그려 두고 위젯(InviteWidget)이 읽는다.
struct InviteShelf: Codable, Equatable {
    let eventID: String
    let name: String
    /// 이 뒤로는 위젯에서 내린다. 지난 행사의 QR 이 홈 화면에 계속 남지 않게.
    let until: Date

    static let groupID = "group.com.leeo.moa"
    static let daysShown = 3
    private static let key = "invite.shelf"
    private static var defaults: UserDefaults? { UserDefaults(suiteName: groupID) }
    private static var qrURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)?.appendingPathComponent("invite-qr.png")
    }

    var openURL: URL { URL(string: "moa://album/\(eventID)")! }

    static func load(now: Date = .now) -> (shelf: InviteShelf, qr: UIImage)? {
        guard let data = defaults?.data(forKey: key), let shelf = try? JSONDecoder().decode(InviteShelf.self, from: data),
              shelf.until > now, let qr = qrURL.flatMap({ UIImage(contentsOfFile: $0.path) }) else { return nil }
        return (shelf, qr)
    }

    static func save(_ shelf: InviteShelf?, qr: UIImage?) {
        guard let shelf, let png = qr?.pngData(), let qrURL, (try? png.write(to: qrURL, options: .atomic)) != nil else {
            defaults?.removeObject(forKey: key)
            return
        }
        defaults?.set(try? JSONEncoder().encode(shelf), forKey: key)
    }
}
