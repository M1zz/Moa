import LeeoKit
import SwiftUI
import UIKit

/// 초대 카드의 배경. 고른 것은 그 앨범에 남는다 (`HostedEvent.inviteStyle`).
enum InviteCardStyle: String, CaseIterable, Identifiable {
    case plain, confetti, balloons, stars, hearts, petals, garland, snow, sea, sunset

    var id: String { rawValue }

    var name: LocalizedStringResource {
        switch self {
        case .plain: "기본"
        case .confetti: "색종이"
        case .balloons: "풍선"
        case .stars: "별빛"
        case .hearts: "하트"
        case .petals: "꽃잎"
        case .garland: "가랜드"
        case .snow: "눈"
        case .sea: "바다"
        case .sunset: "노을"
        }
    }

    /// 글자 색. 배경이 밝으면 짙게, 어두우면 희게.
    fileprivate var ink: Color {
        switch self {
        case .plain, .stars, .snow, .sunset: .white
        case .hearts: Color(red: 0.55, green: 0.14, blue: 0.28)
        case .petals: Color(red: 0.18, green: 0.33, blue: 0.25)
        case .garland: Color(red: 0.27, green: 0.21, blue: 0.16)
        case .sea: Color(red: 0.05, green: 0.29, blue: 0.44)
        case .confetti: Color(red: 0.16, green: 0.20, blue: 0.26)
        case .balloons: Color(red: 0.08, green: 0.27, blue: 0.36)
        }
    }

    /// 꾸밈이 앉는 위쪽 자리. 글자는 그 아래에서 시작한다.
    fileprivate var topInset: CGFloat {
        switch self {
        case .plain: 32
        case .confetti: 72
        case .balloons: 124
        case .stars: 64
        case .hearts, .petals: 72
        case .garland: 112
        case .snow, .sunset: 56
        case .sea: 60
        }
    }

    /// 아래쪽 꾸밈(파도)이 앉는 자리.
    fileprivate var bottomInset: CGFloat { self == .sea ? 92 : 32 }

    private static func fade(_ top: (Double, Double, Double), _ bottom: (Double, Double, Double)) -> LinearGradient {
        LinearGradient(colors: [Color(red: top.0, green: top.1, blue: top.2), Color(red: bottom.0, green: bottom.1, blue: bottom.2)],
                       startPoint: .top, endPoint: .bottom)
    }

    @ViewBuilder
    fileprivate var background: some View {
        switch self {
        case .plain:
            Color(red: 0x14 / 255, green: 0x60 / 255, blue: 0x6E / 255)
        case .confetti:
            Color(red: 1.0, green: 0.98, blue: 0.93)
                .overlay { Canvas { InviteCardArt.confetti(&$0, size: $1) } }
        case .balloons:
            LinearGradient(colors: [Color(red: 0.80, green: 0.92, blue: 1.0), Color(red: 1.0, green: 0.95, blue: 0.92)],
                           startPoint: .top, endPoint: .bottom)
                .overlay { Canvas { InviteCardArt.balloons(&$0, size: $1) } }
        case .stars:
            LinearGradient(colors: [Color(red: 0.06, green: 0.08, blue: 0.24), Color(red: 0.24, green: 0.16, blue: 0.42)],
                           startPoint: .top, endPoint: .bottom)
                .overlay { Canvas { InviteCardArt.stars(&$0, size: $1) } }
        case .hearts:
            Self.fade((1.0, 0.88, 0.91), (1.0, 0.96, 0.94))
                .overlay { Canvas { InviteCardArt.hearts(&$0, size: $1) } }
        case .petals:
            Self.fade((0.93, 0.98, 0.93), (1.0, 0.97, 0.95))
                .overlay { Canvas { InviteCardArt.petals(&$0, size: $1) } }
        case .garland:
            Color(red: 1.0, green: 0.96, blue: 0.84)
                .overlay { Canvas { InviteCardArt.garland(&$0, size: $1) } }
        case .snow:
            Self.fade((0.17, 0.34, 0.60), (0.40, 0.58, 0.82))
                .overlay { Canvas { InviteCardArt.snow(&$0, size: $1) } }
        case .sea:
            Self.fade((0.70, 0.90, 0.99), (0.94, 0.98, 1.0))
                .overlay { Canvas { InviteCardArt.sea(&$0, size: $1) } }
        case .sunset:
            LinearGradient(colors: [Color(red: 0.42, green: 0.22, blue: 0.55), Color(red: 0.93, green: 0.42, blue: 0.40),
                                    Color(red: 0.98, green: 0.66, blue: 0.36)],
                           startPoint: .top, endPoint: .bottom)
                .overlay { Canvas { InviteCardArt.sunset(&$0, size: $1) } }
        }
    }
}

/// 배경 그림. 볼 때마다, 보낼 때마다 같은 그림이어야 하므로 흩뿌리는 자리는 정해진 씨앗에서 나온다.
private enum InviteCardArt {
    struct Seeded {
        var state: UInt64
        mutating func next() -> CGFloat {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat(state >> 40) / CGFloat(1 << 24)
        }
    }

    static let party: [Color] = [
        Color(red: 0.96, green: 0.36, blue: 0.40), Color(red: 1.0, green: 0.74, blue: 0.20),
        Color(red: 0.25, green: 0.70, blue: 0.78), Color(red: 0.55, green: 0.45, blue: 0.90),
        Color(red: 0.98, green: 0.55, blue: 0.72), Color(red: 0.40, green: 0.78, blue: 0.50),
    ]

    /// 위에서 쏟아지는 색종이. 위쪽에 촘촘하고, 글자가 있는 가운데는 비운다.
    static func confetti(_ context: inout GraphicsContext, size: CGSize) {
        var random = Seeded(state: 7)
        for index in 0..<150 {
            let x = random.next() * size.width
            let y = pow(random.next(), 2.4) * size.height
            let angle = Angle.degrees(Double(random.next()) * 360)
            let isRound = random.next() < 0.3
            let inText = x > 30 && x < size.width - 30 && y > 64 && y < size.height - 22
            guard !inText else { continue }
            var piece = context
            piece.translateBy(x: x, y: y)
            piece.rotate(by: angle)
            let shape = isRound
                ? Path(ellipseIn: CGRect(x: -3.5, y: -3.5, width: 7, height: 7))
                : Path(roundedRect: CGRect(x: -3, y: -6.5, width: 6, height: 13), cornerRadius: 1.5)
            piece.fill(shape, with: .color(party[index % party.count]))
        }
    }

    /// 위에 촘촘하고 글자 자리는 비운, 흩뿌릴 자리들. 조각마다 (자리, 크기 0...1, 기울기 0...1).
    static func scatter(_ size: CGSize, seed: UInt64, count: Int, textTop: CGFloat) -> [(CGPoint, CGFloat, CGFloat)] {
        var random = Seeded(state: seed)
        return (0..<count).compactMap { _ in
            let x = random.next() * size.width, y = pow(random.next(), 2.2) * size.height
            let scale = random.next(), tilt = random.next()
            let inText = x > 30 && x < size.width - 30 && y > textTop && y < size.height - 22
            return inText ? nil : (CGPoint(x: x, y: y), scale, tilt)
        }
    }

    static func hearts(_ context: inout GraphicsContext, size: CGSize) {
        let colors = [Color(red: 0.95, green: 0.33, blue: 0.45), Color(red: 0.99, green: 0.58, blue: 0.68),
                      Color(red: 0.86, green: 0.20, blue: 0.36), Color(red: 1.0, green: 0.74, blue: 0.78)]
        for (index, piece) in scatter(size, seed: 11, count: 90, textTop: 62).enumerated() {
            let r = 5 + piece.1 * 9
            var heart = Path()
            heart.move(to: CGPoint(x: 0, y: r))
            heart.addCurve(to: CGPoint(x: -r, y: -r * 0.35), control1: CGPoint(x: -r * 0.55, y: r * 0.55),
                           control2: CGPoint(x: -r, y: r * 0.15))
            heart.addArc(center: CGPoint(x: -r * 0.5, y: -r * 0.35), radius: r * 0.5, startAngle: .degrees(180),
                         endAngle: .degrees(0), clockwise: false)
            heart.addArc(center: CGPoint(x: r * 0.5, y: -r * 0.35), radius: r * 0.5, startAngle: .degrees(180),
                         endAngle: .degrees(0), clockwise: false)
            heart.addCurve(to: CGPoint(x: 0, y: r), control1: CGPoint(x: r, y: r * 0.15),
                           control2: CGPoint(x: r * 0.55, y: r * 0.55))
            var layer = context
            layer.translateBy(x: piece.0.x, y: piece.0.y)
            layer.rotate(by: .degrees(Double(piece.2) * 50 - 25))
            layer.fill(heart, with: .color(colors[index % colors.count]))
        }
    }

    /// 흩날리는 벚꽃잎.
    static func petals(_ context: inout GraphicsContext, size: CGSize) {
        let colors = [Color(red: 0.99, green: 0.71, blue: 0.78), Color(red: 0.97, green: 0.58, blue: 0.69),
                      Color(red: 1.0, green: 0.82, blue: 0.86)]
        for (index, piece) in scatter(size, seed: 5, count: 110, textTop: 62).enumerated() {
            let length = 8 + piece.1 * 8
            var petal = Path()
            petal.move(to: CGPoint(x: 0, y: -length))
            petal.addQuadCurve(to: CGPoint(x: 0, y: length), control: CGPoint(x: length * 0.95, y: 0))
            petal.addQuadCurve(to: CGPoint(x: 0, y: -length), control: CGPoint(x: -length * 0.95, y: 0))
            var layer = context
            layer.translateBy(x: piece.0.x, y: piece.0.y)
            layer.rotate(by: .degrees(Double(piece.2) * 360))
            layer.fill(petal, with: .color(colors[index % colors.count]))
        }
    }

    /// 위에 두 줄로 늘어진 삼각 깃발.
    static func garland(_ context: inout GraphicsContext, size: CGSize) {
        for (row, line) in [(start: CGFloat(4), sag: CGFloat(30), flags: 9), (start: CGFloat(38), sag: CGFloat(26), flags: 8)].enumerated() {
            func point(_ t: CGFloat) -> CGPoint {
                CGPoint(x: -10 + t * (size.width + 20), y: line.start + line.sag * 4 * t * (1 - t))
            }
            var string = Path()
            string.move(to: point(0))
            for step in 1...40 { string.addLine(to: point(CGFloat(step) / 40)) }
            context.stroke(string, with: .color(.black.opacity(0.3)), lineWidth: 1.2)
            for flag in 0..<line.flags {
                let t = (CGFloat(flag) + 0.5) / CGFloat(line.flags)
                let left = point(t - 0.036), right = point(t + 0.036)
                var triangle = Path()
                triangle.move(to: left)
                triangle.addLine(to: right)
                triangle.addLine(to: CGPoint(x: (left.x + right.x) / 2, y: (left.y + right.y) / 2 + 30))
                triangle.closeSubpath()
                context.fill(triangle, with: .color(party[(flag + row * 3) % party.count]))
            }
        }
    }

    static func snow(_ context: inout GraphicsContext, size: CGSize) {
        var random = Seeded(state: 3)
        for _ in 0..<150 {
            let x = random.next() * size.width, y = random.next() * size.height
            let big = random.next() < 0.3
            let inText = x > 30 && x < size.width - 30 && y > 50 && y < size.height - 22
            let radius = big && !inText ? 3 + random.next() * 4 : 0.8 + random.next() * 1.4
            context.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)),
                         with: .color(.white.opacity(big && !inText ? 0.9 : 0.55)))
        }
    }

    /// 위에는 해, 아래에는 세 겹 파도.
    static func sea(_ context: inout GraphicsContext, size: CGSize) {
        context.fill(Path(ellipseIn: CGRect(x: size.width - 74, y: -34, width: 108, height: 108)),
                     with: .color(Color(red: 1.0, green: 0.84, blue: 0.36)))
        let waves: [(top: CGFloat, phase: CGFloat, color: Color)] = [
            (74, 0, Color(red: 0.55, green: 0.82, blue: 0.93)), (56, 1.6, Color(red: 0.30, green: 0.68, blue: 0.86)),
            (36, 3.1, Color(red: 0.12, green: 0.52, blue: 0.74)),
        ]
        for wave in waves {
            var path = Path()
            path.move(to: CGPoint(x: 0, y: size.height))
            for step in 0...60 {
                let x = size.width * CGFloat(step) / 60
                path.addLine(to: CGPoint(x: x, y: size.height - wave.top + sin(x / 26 + wave.phase) * 7))
            }
            path.addLine(to: CGPoint(x: size.width, y: size.height))
            path.closeSubpath()
            context.fill(path, with: .color(wave.color))
        }
    }

    /// 지는 해의 빛무리와 가장자리의 구름 띠.
    static func sunset(_ context: inout GraphicsContext, size: CGSize) {
        for (radius, opacity) in [(CGFloat(150), 0.10), (105, 0.12), (62, 0.16)] {
            context.fill(Path(ellipseIn: CGRect(x: size.width / 2 - radius, y: size.height - radius * 0.75,
                                                width: radius * 2, height: radius * 2)),
                         with: .color(Color(red: 1.0, green: 0.93, blue: 0.65).opacity(opacity)))
        }
        let clouds: [(x: CGFloat, y: CGFloat, width: CGFloat)] = [
            (-30, 26, 130), (size.width - 120, 14, 160), (size.width - 60, 40, 90), (-50, size.height * 0.36, 80),
            (size.width - 26, size.height * 0.52, 80), (-40, size.height * 0.78, 76),
        ]
        for cloud in clouds {
            context.fill(Path(roundedRect: CGRect(x: cloud.x, y: cloud.y, width: cloud.width, height: 9), cornerRadius: 4.5),
                         with: .color(.white.opacity(0.22)))
        }
    }

    /// 위쪽 양 모서리에 떠 있는 풍선 여섯.
    static func balloons(_ context: inout GraphicsContext, size: CGSize) {
        let w = size.width
        let all: [(x: CGFloat, y: CGFloat, r: CGFloat, color: Int)] = [
            (16, 92, 24, 2), (w - 16, 94, 24, 5), (92, 40, 27, 1), (w - 94, 38, 27, 4), (46, 54, 32, 0), (w - 46, 52, 32, 3),
        ]
        for balloon in all {
            let body = CGRect(x: balloon.x - balloon.r * 0.84, y: balloon.y - balloon.r,
                              width: balloon.r * 1.68, height: balloon.r * 2)
            let bottom = CGPoint(x: balloon.x, y: body.maxY)
            var string = Path()
            string.move(to: CGPoint(x: bottom.x, y: bottom.y + 5))
            string.addCurve(to: CGPoint(x: bottom.x + 3, y: bottom.y + 44),
                            control1: CGPoint(x: bottom.x - 7, y: bottom.y + 18),
                            control2: CGPoint(x: bottom.x + 8, y: bottom.y + 30))
            context.stroke(string, with: .color(.black.opacity(0.25)), lineWidth: 1)
            var knot = Path()
            knot.move(to: CGPoint(x: bottom.x, y: bottom.y - 2))
            knot.addLine(to: CGPoint(x: bottom.x - 4, y: bottom.y + 6))
            knot.addLine(to: CGPoint(x: bottom.x + 4, y: bottom.y + 6))
            knot.closeSubpath()
            context.fill(knot, with: .color(party[balloon.color]))
            context.fill(Path(ellipseIn: body), with: .color(party[balloon.color]))
            let shine = CGRect(x: body.minX + body.width * 0.2, y: body.minY + body.height * 0.14,
                               width: body.width * 0.22, height: body.height * 0.3)
            context.fill(Path(ellipseIn: shine), with: .color(.white.opacity(0.4)))
        }
    }

    /// 밤하늘: 잔별은 어디에나, 반짝이는 큰 별은 위와 가장자리에만.
    static func stars(_ context: inout GraphicsContext, size: CGSize) {
        var random = Seeded(state: 21)
        for _ in 0..<70 {
            let x = random.next() * size.width, y = random.next() * size.height
            let radius = 0.6 + random.next() * 1.1
            context.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)),
                         with: .color(.white.opacity(0.35 + Double(random.next()) * 0.45)))
        }
        for _ in 0..<26 {
            let x = random.next() * size.width, y = pow(random.next(), 1.8) * size.height
            let radius = 4 + random.next() * 7
            let inText = x > 34 && x < size.width - 34 && y > 54 && y < size.height - 20
            guard !inText else { continue }
            var sparkle = Path()
            for step in 0..<8 {
                let angle = CGFloat(step) * .pi / 4
                let reach = step.isMultiple(of: 2) ? radius : radius * 0.28
                let point = CGPoint(x: x + cos(angle) * reach, y: y + sin(angle) * reach)
                if step == 0 { sparkle.move(to: point) } else { sparkle.addLine(to: point) }
            }
            sparkle.closeSubpath()
            context.fill(sparkle, with: .color(Color(red: 1.0, green: 0.90, blue: 0.60)))
        }
    }
}

/// 초대 카드: 앨범 이름, 사진을 보내 달라는 한마디, QR. 그림 한 장이라 단톡방이나 메시지에 그대로 보낸다.
///
/// 보내는 그림이 받는 사람 화면에서 늘 같아야 하므로 색 · 글자 크기 · 너비는 기기 설정을 따르지 않는다.
struct InviteCard: View {
    let albumName: String
    let message: String
    let qr: UIImage?
    var style = InviteCardStyle.plain

    static let width: CGFloat = 340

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
                // 영어처럼 긴 말은 두 줄이 된다. 줄여 '…' 로 끝나면 받는 사람이 문장 끝을 못 본다(QA 12-16).
                Text("카메라로 QR을 찍으면 바로 보낼 수 있어요")
                    .font(.footnote)
                    .fixedSize(horizontal: false, vertical: true)
                Text(Self.appName)
                    .font(.footnote.bold())
                    .opacity(0.7)
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(style.ink)
        .padding(.horizontal, 28)
        .padding(.top, style.topInset)
        .padding(.bottom, style.bottomInset)
        .frame(width: Self.width)
        .background(style.background)
        .dynamicTypeSize(.large)
    }

    private static var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "SendMe"
    }
}

/// 초대 카드를 보고, 배경을 고르고, 한마디를 고치고, 보낸다. 한마디를 비워 두면 기본 문구가 들어간다.
struct InviteCardSheet: View {
    let event: HostedEvent
    let invitation: DirectInvitation

    @Environment(EventStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var custom: String
    @State private var style: InviteCardStyle
    @State private var sharing: ShareItems?

    init(event: HostedEvent, invitation: DirectInvitation) {
        self.event = event
        self.invitation = invitation
        _custom = State(initialValue: event.inviteMessage ?? "")
        var style = event.inviteStyle.flatMap(InviteCardStyle.init) ?? .plain
        #if DEBUG
        // `-moa-invite-style balloons`: 그 배경으로 연다 (확인 · 스크린샷용).
        if let forced = UserDefaults.standard.string(forKey: "moa-invite-style").flatMap(InviteCardStyle.init) { style = forced }
        #endif
        _style = State(initialValue: style)
    }

    private var defaultMessage: String {
        String(localized: "여기에 사진을 모으고 있어요. 찍은 사진을 보내 주세요!")
    }

    private var message: String {
        let trimmed = custom.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? defaultMessage : trimmed
    }

    /// 보낼 그림 그대로. 화면에도 이 그림을 보여 주므로, 좁은 화면에서는 줄어들 뿐 잘리지 않는다.
    private var cardImage: UIImage? {
        let card = InviteCard(albumName: event.name, message: message,
                              qr: QRCodeRenderer.image(for: invitation.url.absoluteString), style: style)
            .environment(\.locale, locale)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        return renderer.uiImage
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if let cardImage {
                        Image(uiImage: cardImage)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
                            .accessibilityLabel(Text(verbatim: "\(event.name). \(message)"))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("배경")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 12) {
                            ForEach(InviteCardStyle.allCases) { swatch($0) }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("함께 보낼 말")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        TextField("함께 보낼 말", text: $custom, prompt: Text(defaultMessage), axis: .vertical)
                            .lineLimit(2...5)
                            .textFieldStyle(.roundedBorder)
                    }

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
                }
                .frame(maxWidth: InviteCard.width)
                .padding()
                .frame(maxWidth: .infinity)
            }
            // 피사계 심도: 공유 시트가 뜬 동안 카드 화면이 뒤로 물러난다.
            .leeoDepth(sharing != nil)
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
        // 고른 배경과 고친 한마디는 이 앨범에 남겨, 다음에 열어도 그대로다.
        .onDisappear {
            let trimmed = custom.trimmingCharacters(in: .whitespacesAndNewlines)
            store.setInvite(message: trimmed.isEmpty ? nil : trimmed,
                            style: style == .plain ? nil : style.rawValue, for: event.id)
        }
    }

    private func swatch(_ option: InviteCardStyle) -> some View {
        Button {
            style = option
        } label: {
            VStack(spacing: 6) {
                // 카드 위쪽 한 조각을 줄여 보여 준다.
                option.background
                    .frame(width: 156, height: 156)
                    .scaleEffect(1.0 / 3, anchor: .topLeading)
                    .frame(width: 52, height: 52, alignment: .topLeading)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(option == style ? Color.accentColor : Color(.separator),
                                          lineWidth: option == style ? 3 : 1)
                    }
                Text(option.name)
                    .font(.caption)
                    .foregroundStyle(option == style ? .primary : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(option == style ? .isSelected : [])
    }

    /// 카드 그림에 한마디와 링크를 글로도 붙인다. 그림을 받은 사람이 QR을 못 찍어도 링크를 누르면 된다.
    private func share() {
        guard let cardImage else { return }
        sharing = ShareItems(items: [cardImage, "\(message)\n\(invitation.url.absoluteString)"])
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
