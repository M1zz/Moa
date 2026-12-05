import AVKit
import ImageIO
import SwiftUI

/// What the album has received but not put in Photos yet. The user looks through it, marks
/// anything sent by mistake or with bad intent "don't accept", and puts the rest in at once.
struct PendingPhotosView: View {
    @Environment(EventStore.self) private var store
    let event: HostedEvent

    @State private var opened: OpenedPending?
    @State private var failure: String?

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 3)]

    private var items: [PendingPhoto] { event.pending ?? [] }
    private var isSaving: Bool { store.savingPending.contains(event.id) }

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("확인할 사진 \(items.count)개")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text("아직 사진첩에 담기지 않았어요. 눌러서 크게 보고, 받고 싶지 않은 사진은 받지 않기로 표시하세요. 표시한 사진은 담기지 않고 지워져요.")
                    .font(.body)
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: columns, spacing: 3) {
                    ForEach(items) { item in
                        cell(item)
                    }
                }

                Button {
                    Task { await save() }
                } label: {
                    HStack(spacing: 8) {
                        if isSaving { ProgressView() }
                        Label(saveTitle, systemImage: keepCount == 0 ? "trash" : "square.and.arrow.down.on.square")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(isSaving)

                if let failure {
                    Text(failure)
                        .font(.body)
                        .foregroundStyle(.red)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .fullScreenCover(item: $opened) { opened in
                PendingPagerView(eventID: event.id, startID: opened.id)
                    .coverConfined()
            }
        }
    }

    private var declinedCount: Int { items.filter(\.declined).count }
    private var keepCount: Int { items.count - declinedCount }

    private var saveTitle: String {
        if declinedCount == 0 { return String(localized: "모두 사진첩에 담기") }
        if keepCount == 0 { return String(localized: "\(declinedCount)개 모두 받지 않기") }
        return String(localized: "\(keepCount)개 담고 \(declinedCount)개는 받지 않기")
    }

    private func cell(_ item: PendingPhoto) -> some View {
        Button {
            opened = OpenedPending(id: item.id)
        } label: {
            PendingThumbnail(item: item, eventID: event.id)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Self.label(for: item))
        .accessibilityValue(item.declined ? Text("받지 않기로 표시됨") : Text(""))
        .overlay(alignment: .topTrailing) {
            Button {
                store.setDeclined(!item.declined, itemID: item.id, eventID: event.id)
            } label: {
                Image(systemName: item.declined ? "nosign" : "circle")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white, item.declined ? .red : .clear)
                    .shadow(radius: 2)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.declined ? "다시 받기" : "이건 받지 않기")
        }
        .disabled(isSaving)
    }

    private func save() async {
        failure = nil
        do {
            let failed = try await store.savePending(eventID: event.id)
            if failed > 0 { failure = String(localized: "\(failed)개를 담지 못했어요. 다시 시도해 주세요.") }
        } catch {
            failure = error.localizedDescription
        }
    }

    static func label(for item: PendingPhoto) -> String {
        let when = item.capturedAt?.formatted(date: .abbreviated, time: .shortened) ?? String(localized: "촬영 시각 모름")
        switch (item.uploader, item.isVideo) {
        case let (name?, true): return String(localized: "\(name) 님이 보낸 동영상, \(when)")
        case let (name?, false): return String(localized: "\(name) 님이 보낸 사진, \(when)")
        case (nil, true): return String(localized: "동영상, \(when)")
        case (nil, false): return String(localized: "사진, \(when)")
        }
    }
}

private struct OpenedPending: Identifiable {
    let id: String
}

private struct PendingThumbnail: View {
    let item: PendingPhoto
    let eventID: String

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
            .overlay {
                if item.declined { Color.black.opacity(0.6) }
            }
            .overlay(alignment: .bottomTrailing) {
                if item.pairedVideo != nil {
                    badge("livephoto")
                } else if item.isVideo {
                    badge("video.fill")
                }
            }
            .overlay(alignment: .bottom) {
                if let uploader = item.uploader, !uploader.isEmpty {
                    Text(uploader)
                        .font(.body)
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
            .task(id: item.id) {
                image = await PendingImageLoader.image(for: item, eventID: eventID, maxPixel: 300)
            }
    }

    private func badge(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.body)
            .foregroundStyle(.white)
            .shadow(radius: 2)
            .padding(5)
            .padding(.bottom, item.uploader?.isEmpty == false ? 28 : 0)
    }
}

/// Full-screen look at what is waiting, with the "don't accept" mark right there.
private struct PendingPagerView: View {
    @Environment(EventStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let eventID: String

    @State private var currentID: String

    init(eventID: String, startID: String) {
        self.eventID = eventID
        _currentID = State(initialValue: startID)
    }

    private var items: [PendingPhoto] { store.event(id: eventID)?.pending ?? [] }
    private var current: PendingPhoto? { items.first { $0.id == currentID } }

    var body: some View {
        NavigationStack {
            TabView(selection: $currentID) {
                ForEach(items) { item in
                    PendingFullView(item: item, eventID: eventID)
                        .accessibilityLabel(PendingPhotosView.label(for: item))
                        .tag(item.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .background(Color.black)
            .safeAreaInset(edge: .bottom) {
                if let current {
                    VStack(spacing: 12) {
                        if let sender = current.uploader, !sender.isEmpty {
                            Text("\(sender) 님이 보냈어요")
                                .font(.body)
                                .foregroundStyle(.white)
                        }
                        Button {
                            store.setDeclined(!current.declined, itemID: current.id, eventID: eventID)
                        } label: {
                            Label(current.declined ? "다시 받기" : "이건 받지 않기",
                                  systemImage: current.declined ? "arrow.uturn.backward" : "nosign")
                                .font(.headline)
                                .frame(maxWidth: 360)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .tint(current.declined ? .gray : .red)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(.black)
                }
            }
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle(current?.declined == true ? Text("받지 않기로 표시됨") : Text(""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Label("닫기", systemImage: "xmark") }
                }
            }
        }
        // Everything was put in (or the album went away) while this was open.
        .onChange(of: items.isEmpty) { _, isEmpty in
            if isEmpty { dismiss() }
        }
    }
}

private struct PendingFullView: View {
    let item: PendingPhoto
    let eventID: String

    @State private var image: UIImage?
    @State private var player: AVPlayer?

    var body: some View {
        ZStack {
            Color.black
            if let player {
                VideoPlayer(player: player)
            } else if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                ProgressView()
                    .tint(.white)
            }
        }
        .task(id: item.id) {
            if item.isVideo, let url = PendingFiles.url(item.video, of: item, eventID: eventID) {
                player = AVPlayer(url: url)
            } else {
                image = await PendingImageLoader.image(for: item, eventID: eventID, maxPixel: 2400)
            }
        }
        .onDisappear { player?.pause() }
    }
}

enum PendingImageLoader {
    /// The still itself, or a frame from the start of a video, scaled down off the main actor.
    static func image(for item: PendingPhoto, eventID: String, maxPixel: CGFloat) async -> UIImage? {
        let photo = PendingFiles.url(item.photo, of: item, eventID: eventID)
        let video = PendingFiles.url(item.video, of: item, eventID: eventID)
        return await Task.detached(priority: .userInitiated) { () -> UIImage? in
            if let photo {
                let options: [CFString: Any] = [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: maxPixel,
                ]
                guard let source = CGImageSourceCreateWithURL(photo as CFURL, nil),
                      let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
                return UIImage(cgImage: cgImage)
            }
            guard let video else { return nil }
            let generator = AVAssetImageGenerator(asset: AVURLAsset(url: video))
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: maxPixel, height: maxPixel)
            guard let cgImage = try? await generator.image(at: .zero).image else { return nil }
            return UIImage(cgImage: cgImage)
        }.value
    }
}
