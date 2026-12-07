import SwiftUI

struct CreateEventView: View {
    @Environment(EventStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var memberName = MemberName.current
    /// Remembers the last choice for the next album.
    @AppStorage("createEvent.makesAlbum") private var makesAlbum = true
    @State private var isSubmitting = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("예: 우리 가족, 제주 여행", text: $name)
                        .submitLabel(.done)
                } header: {
                    Text("앨범 이름")
                }

                Section {
                    Toggle("사진 앱에 앨범 따로 만들기", isOn: $makesAlbum)
                } header: {
                    Text("받은 사진 저장")
                        .font(.body)
                } footer: {
                    Group {
                        if makesAlbum {
                            Text("받은 사진이 찍은 날짜 자리에 들어가고, 사진 앱에 같은 이름의 앨범으로도 모여요.")
                        } else {
                            Text("앨범 없이 사진 앱 보관함의 찍은 날짜 자리에 바로 들어가요.")
                        }
                    }
                    .font(.body)
                }

                Section {
                    TextField("이름", text: $memberName)
                        .textContentType(.name)
                } header: {
                    Text("멤버들에게 보일 이름")
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(Color("Sunset"))
                    }
                }
            }
            .navigationTitle("새 공유 앨범")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(isSubmitting)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Label("취소", systemImage: "xmark") }
                        .disabled(isSubmitting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSubmitting {
                        ProgressView()
                    } else {
                        Button {
                            Task { await submit() }
                        } label: {
                            Label("만들기", systemImage: "checkmark")
                        }
                        .disabled(trimmedName.isEmpty)
                    }
                }
            }
        }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func submit() async {
        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }
        MemberName.set(memberName)
        do {
            _ = try await store.createEvent(name: trimmedName, makesAlbum: makesAlbum)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
