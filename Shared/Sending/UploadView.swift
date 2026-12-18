import PhotosUI
import SwiftUI

/// Name, picker and what was sent. The App Clip and the app's "send photos" sheet both show it
/// once they have the host's invitation. The album name and what sending does lead only for a
/// guest: a member opens this from the album's own screen and has read it when joining.
struct UploadView: View {
    @Environment(UploadModel.self) private var model
    @State private var isPicking = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 새 디자인(`design.new`): App Clip 으로 처음 온 사람에게 누가 세운 안내판인지(앱 이름) 한 줄로 밝힌다.
    private let newDesign = UserDefaults.standard.bool(forKey: "leeo.preview.design.new")

    var body: some View {
        @Bindable var model = model

        List {
            if case .guest = model.route {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        if newDesign {
                            Text(ClipText.appName)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Text(model.eventName ?? "")
                            .font(.title2.bold())
                        Text("고른 사진과 동영상이 원본 그대로, 찍은 시각 그대로 앨범 멤버 모두의 사진 앱에 들어가요.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }

            Section {
                TextField("이름 (선택)", text: $model.uploaderName)
                    .textContentType(.name)
            } header: {
                Text("보내는 사람")
            }

            Section {
                Button {
                    isPicking = true
                } label: {
                    Label("사진·동영상 고르기", systemImage: "photo.on.rectangle.angled")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(Color("OnLagoon"))
                .controlSize(.large)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            if !model.sendingItems.isEmpty {
                Section {
                    grid(model.sendingItems)
                } header: {
                    Text("보내는 중")
                } footer: {
                    Text("다 보낼 때까지 이 화면을 켜 두세요.")
                }
            }

            if !model.failedItems.isEmpty {
                Section {
                    grid(model.failedItems)
                    Button {
                        model.retryFailed()
                    } label: {
                        Label("다시 보내기", systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                } header: {
                    Text("보내지 못함")
                }
            }

            if !model.sentItems.isEmpty {
                Section {
                    grid(model.sentItems)
                } header: {
                    Text("\(model.doneCount)/\(model.items.count) 보냄")
                        .contentTransition(.numericText(value: Double(model.doneCount)))
                } footer: {
                    if model.doneCount == model.items.count {
                        Text("모두 보냈어요. 고마워요! 멤버들이 앱을 열면 각자의 사진 앱에 들어가요.")
                    }
                }
            }
        }
        .animation(reduceMotion ? nil : .default, value: model.items)
        .sheet(isPresented: $isPicking) {
            MediaPicker(library: model.picksFromLibrary ? .shared() : nil) { results in
                model.upload(results)
            }
            .ignoresSafeArea()
        }
    }

    private func grid(_ items: [UploadModel.UploadItem]) -> some View {
        SentPhotosView(items: items)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
    }
}

enum ClipText {
    /// 홈 화면에 보이는 앱 이름(언어별). 보내죠 · SendMe.
    static var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? ""
    }
}
