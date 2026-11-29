import Photos
import SwiftUI
import LeeoKit

/// Grid of everything the event has received, read from its Photos album.
struct ReceivedPhotosView: View {
    let assets: [PHAsset]
    /// Photos asset id → who sent it. Photos itself has no field for this, so the app keeps it.
    let uploaders: [String: String]

    @State private var opened: OpenedAsset?

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 3)]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if assets.isEmpty {
                Text("아직 받은 사진이 없어요. QR을 보여주면 여기에 쌓여요.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text("받은 사진 \(assets.count)개")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)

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
            AssetPagerView(assets: assets, uploaders: uploaders, startIndex: opened.index)
                .coverConfined()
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

    @Environment(\.dismiss) private var dismiss
    @State private var index: Int
    @State private var isDeleting = false

    init(assets: [PHAsset], uploaders: [String: String], startIndex: Int) {
        self.assets = assets
        self.uploaders = uploaders
        self.startIndex = startIndex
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
                        Image(systemName: "trash")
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
        // Photos asks the user to confirm; the grid updates through the library observer.
        let deleted = await PhotoLibraryService.delete(assets: [assets[index]])
        if deleted { dismiss() }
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
                } else {
                    ProgressView()
                        .tint(.white)
                }
            }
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
