//
//  InviteWidget.swift
//
//  홈 화면: 지금 모으는 앨범의 QR 을 크게. 옆 사람이 카메라로 찍으면 바로 사진을 보낸다. 무료.
//  앨범을 만들고 사흘이 지나면 저절로 내려간다.
//

import SwiftUI
import WidgetKit

struct InviteEntry: TimelineEntry {
    let date: Date
    var shelf: InviteShelf?
    var qr: UIImage?
}

struct InviteProvider: TimelineProvider {
    private var entry: InviteEntry {
        let now = InviteShelf.load()
        return InviteEntry(date: .now, shelf: now?.shelf, qr: now?.qr)
    }

    func placeholder(in context: Context) -> InviteEntry { InviteEntry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (InviteEntry) -> Void) { completion(entry) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<InviteEntry>) -> Void) {
        let now = entry
        completion(Timeline(entries: [now] + (now.shelf.map { [InviteEntry(date: $0.until)] } ?? []), policy: .never))
    }
}

struct InviteWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: InviteEntry

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // QR 은 어두운 화면에서도 흰 바탕이라야 잘 찍힌다
            .containerBackground(entry.qr == nil ? AnyShapeStyle(.background) : AnyShapeStyle(.white), for: .widget)
            .widgetURL(entry.shelf?.openURL)
    }

    @ViewBuilder private var content: some View {
        if let shelf = entry.shelf, let qr = entry.qr {
            VStack(spacing: 8) {
                Image(uiImage: qr).interpolation(.none).resizable().keepsColorWhenTinted().scaledToFit()
                    .accessibilityLabel(Text("사진 보내기 QR 코드"))
                if family == .systemLarge {
                    Text(shelf.name).font(.title3.bold()).lineLimit(1)
                    Text("카메라로 찍으면 사진을 보낼 수 있어요").font(.subheadline).foregroundStyle(.black.opacity(0.6)).lineLimit(2)
                }
            }
            .foregroundStyle(.black)
            .multilineTextAlignment(.center)
            .padding(family == .systemLarge ? 16 : 4)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "qrcode").font(.title)
                Text("새 앨범을 만들면 QR이 여기 보여요").font(.subheadline.weight(.semibold)).multilineTextAlignment(.center).minimumScaleFactor(0.8)
            }
            .padding(16)
        }
    }
}

private extension Image {
    /// 틴트 홈 화면에서도 QR 은 원래 색으로 (iOS 18+)
    @ViewBuilder func keepsColorWhenTinted() -> some View {
        if #available(iOS 18, *) { widgetAccentedRenderingMode(.fullColor) } else { self }
    }
}

@main
struct InviteWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "InviteWidget", provider: InviteProvider()) { InviteWidgetView(entry: $0) }
            .configurationDisplayName("초대 QR")
            .description("지금 모으는 앨범의 QR을 홈 화면에 띄워 옆 사람이 바로 찍게 해요.")
            .supportedFamilies([.systemSmall, .systemLarge])
            .contentMarginsDisabled()
    }
}
