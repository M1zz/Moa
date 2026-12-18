import OSLog

/// 받기 · 멀리서 가져오기 · 사진첩에 담기가 실패한 까닭을 출시 빌드에서도 남긴다(콘솔 앱 · sysdiagnose).
/// 초대 링크에는 앨범 키가 들어 있어 가린다(`.private`).
enum Log {
    static let receive = Logger(subsystem: "com.leeo.moa", category: "receive")
    static let remote = Logger(subsystem: "com.leeo.moa", category: "remote")
    static let photos = Logger(subsystem: "com.leeo.moa", category: "photos")
    /// 한 번에 수백 장을 사진첩에 담거나 멤버들의 사진을 가져오는 구간을 Instruments 에서 잰다.
    static let signposter = OSSignposter(subsystem: "com.leeo.moa", category: .pointsOfInterest)
}
