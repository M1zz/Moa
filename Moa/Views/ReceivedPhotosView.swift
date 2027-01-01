import Photos
import SwiftUI
import LeeoKit

/// Grid of everything the event has received, read from its Photos album.
struct ReceivedPhotosView: View {
    let assets: [PHAsset]
    /// Photos asset id → who sent it. Photos itself has no field for this, so the app keeps it.
    let uploaders: [String: String]
    /// 앨범 이름. 여울에 순간으로 남길 때 제목이 된다.
    var albumName = ""
    /// Off while photos are still waiting to be looked at: the album isn't really empty then.
    var showsEmptyHint = true
    /// Takes one photo out of the album. Returns false when it stayed.
    let onRemove: (PHAsset) async -> Bool

    @State private var opened: OpenedAsset?

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 3)]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if assets.isEmpty {
                if showsEmptyHint {
                Text("아직 받은 사진이 없어요. QR을 보여주면 여기에 쌓여요.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                HStack(alignment: .firstTextBaseline) {
                    Text("받은 사진 \(assets.count)개")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                        .leeoRolling(assets.count)
                    Spacer()
                    // 모인 사진을 여울 타임라인의 한 순간으로. 사진은 이미 사진 앱에 있어서, 여울이 그날 사진을 찾아 보여 준다.
                    if busiestDay != nil {
                        Button("여울에 남기기", systemImage: "arrow.up.forward.app", action: openYeoul)
                            .font(.subheadline)
                    }
                }

                LazyVGrid(columns: columns, spacing: 3) {
                    ForEach(Array(assets.enumerated()), id: \.element.localIdentifier) { index, asset in
                        Button {
                            opened = OpenedAsset(index: index)
                        } label: {
                            AssetThumbnail(asset: asset, uploader: uploaders[asset.localIdentifier])
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Self.label(for: asset, uploaders: uploaders))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        #if DEBUG
        // `-moa-open-photo`: opens the second photo full screen, for the App Store screenshot.
        .onChange(of: assets.count) {
            guard ProcessInfo.processInfo.arguments.contains("-moa-open-photo"), opened == nil,
                  assets.count > 1 else { return }
            opened = OpenedAsset(index: 1)
        }
        #endif
        .fullScreenCover(item: $opened) { opened in
            AssetPagerView(assets: assets, uploaders: uploaders, startIndex: opened.index, onRemove: onRemove)
                .coverConfined()
        }
    }

    /// 사진이 가장 많이 찍힌 날. 행사가 있던 날이다.
    private var busiestDay: Date? {
        let days = Dictionary(grouping: assets.compactMap(\.creationDate)) { Calendar.current.startOfDay(for: $0) }
        return days.max { $0.value.count < $1.value.count }?.key
    }

    /// 여울을 그날 날짜와 앨범 이름이 채워진 '순간 추가' 로 연다. 여울이 없으면 App Store 의 여울로.
    private func openYeoul() {
        guard let busiestDay else { return }
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        var link = URLComponents()
        link.scheme = "com.leeo.yeoul"
        link.host = "handoff"
        link.path = "/moment"
        link.queryItems = [
            URLQueryItem(name: "date", value: formatter.string(from: busiestDay)),
            URLQueryItem(name: "title", value: albumName),
        ]
        guard let url = link.url else { return }
        UIApplication.shared.open(url) { opened in
            if !opened, let store = URL(string: "https://apps.apple.com/app/id6808471728") {
                UIApplication.shared.open(store)
            }
        }
    }

    static func label(for asset: PHAsset, uploaders: [String: String]) -> String {
        let when = asset.creationDate?.formatted(date: .abbreviated, time: .shortened) ?? String(localized: "촬영 시각 모름")
        let isVideo = asset.mediaType == .video
        switch (uploaders[asset.localIdentifier], isVideo) {
        case let (name?, true): return String(localized: "\(name) 님이 보낸 동영상, \(when)")
        case let (name?, false): return String(localized: "\(name) 님이 보낸 사진, \(when)")
        case (nil, true): return String(localized: "동영상, \(when)")
        case (nil, false): return String(localized: "사진, \(when)")
        }
    }
}

private struct OpenedAsset: Identifiable {
    let index: Int
    var id: Int { index }
}

struct AssetThumbnail: View {
    let asset: PHAsset
    var uploader: String?

    @State private var image: UIImage?

    var body: some View {
        Color(.secondarySystemBackground)
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if asset.mediaSubtypes.contains(.photoLive) {
                    badge("livephoto")
                } else if asset.mediaType == .video {
                    badge("video.fill")
                }
            }
            .overlay(alignment: .bottom) {
                if let uploader {
                    Text(uploader)
                        .font(.caption)
                        .lineLimit(1)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.black.opacity(0.45))
                }
            }
            .clipped()
            .contentShape(Rectangle())
            .task(id: asset.localIdentifier) {
                image = await AssetImageLoader.image(
                    for: asset,
                    targetSize: CGSize(width: 300, height: 300),
                    contentMode: .aspectFill
                )
            }
    }

    private func badge(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.caption)
            .foregroundStyle(.white)
            .shadow(radius: 2)
            .padding(5)
    }
}

/// Full-screen viewer with swipe between photos.
struct AssetPagerView: View {
    let assets: [PHAsset]
    let uploaders: [String: String]
    let startIndex: Int
    let onRemove: (PHAsset) async -> Bool

    @Environment(\.dismiss) private var dismiss
    @State private var index: Int
    @State private var isDeleting = false

    init(assets: [PHAsset], uploaders: [String: String], startIndex: Int,
         onRemove: @escaping (PHAsset) async -> Bool) {
        self.assets = assets
        self.uploaders = uploaders
        self.startIndex = startIndex
        self.onRemove = onRemove
        _index = State(initialValue: startIndex)
    }

    var body: some View {
        NavigationStack {
            TabView(selection: $index) {
                ForEach(Array(assets.enumerated()), id: \.element.localIdentifier) { offset, asset in
                    AssetFullImage(asset: asset)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(ReceivedPhotosView.label(for: asset, uploaders: uploaders))
                        .accessibilityAddTraits(.isImage)
                        .tag(offset)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .background(Color.black)
            .safeAreaInset(edge: .bottom) {
                if let sender {
                    Text("\(sender) 님이 보냈어요")
                        .font(.body)
                        .foregroundStyle(.white)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                        .background(.black)
                }
            }
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Label("닫기", systemImage: "xmark") }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(role: .destructive) {
                        Task { await delete() }
                    } label: {
                        LeeoPhaseIcon(isDeleting ? .loading : .idle, idle: "trash")
                    }
                    .disabled(isDeleting)
                    .accessibilityLabel("사진 삭제")
                }
            }
        }
    }

    private var title: String {
        guard assets.indices.contains(index) else { return "" }
        return assets[index].creationDate?.formatted(date: .abbreviated, time: .shortened) ?? ""
    }

    private var sender: String? {
        guard assets.indices.contains(index) else { return nil }
        return uploaders[assets[index].localIdentifier]
    }

    private func delete() async {
        guard assets.indices.contains(index) else { return }
        isDeleting = true
        defer { isDeleting = false }
        // The grid updates through the library observer.
        if await onRemove(assets[index]) { dismiss() }
    }
}

struct AssetFullImage: View {
    let asset: PHAsset

    @State private var image: UIImage?

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color.black
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .transition(.leeoBlur)
                } else {
                    ProgressView()
                        .tint(.white)
                }
            }
            .animation(.easeOut(duration: 0.3), value: image != nil)
            .task(id: asset.localIdentifier) {
                let scale = UIScreen.main.scale
                image = await AssetImageLoader.image(
                    for: asset,
                    targetSize: CGSize(width: proxy.size.width * scale, height: proxy.size.height * scale),
                    contentMode: .aspectFit
                )
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }
}
