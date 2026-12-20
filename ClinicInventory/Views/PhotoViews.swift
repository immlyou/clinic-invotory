import PhotosUI
import SwiftUI
import UIKit

struct PhotoPickerButton: View {
    var title: String = "拍照或選取照片"
    @Binding var attachment: PhotoAttachment?
    var existingURL: String?

    @State private var pickerItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var showPreview = false
    @State private var cameraUnavailable = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                thumbnail
                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    HStack {
                        Button {
                            if CameraAvailability.hasCamera {
                                showCamera = true
                            } else {
                                cameraUnavailable = true
                            }
                        } label: {
                            Label("相機", systemImage: "camera.fill")
                        }
                        .buttonStyle(.bordered)

                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            Label("相簿", systemImage: "photo.on.rectangle")
                        }
                        .buttonStyle(.bordered)
                    }
                    if attachment != nil {
                        Button("移除新照片", role: .destructive) {
                            attachment = nil
                        }
                        .font(.caption)
                    }
                }
                Spacer()
            }
        }
        .onChange(of: pickerItem) { _, newValue in
            Task { await loadPickerItem(newValue) }
        }
        .sheet(isPresented: $showCamera) {
            CameraCaptureView { image in
                apply(image)
            }
            .ignoresSafeArea()
        }
        .fullScreenCover(isPresented: $showPreview) {
            PhotoPreviewView(
                image: attachment?.image,
                urlString: attachment == nil ? existingURL : nil
            )
        }
        .alert("此裝置沒有相機", isPresented: $cameraUnavailable) {
            Button("好", role: .cancel) {}
        } message: {
            Text("模擬器無法拍照，請改從相簿選取照片。")
        }
    }

    @ViewBuilder
    private var thumbnail: some View {
        Button {
            if attachment != nil || !(existingURL ?? "").isEmpty {
                showPreview = true
            }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(ClinicTheme.accentSoft)
                    .frame(width: 72, height: 72)
                if let image = attachment?.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 72, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else if let existingURL, let url = URL(string: existingURL) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        default:
                            Image(systemName: "photo")
                                .foregroundStyle(ClinicTheme.accent)
                        }
                    }
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    Image(systemName: "camera.viewfinder")
                        .font(.title2)
                        .foregroundStyle(ClinicTheme.accent)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func loadPickerItem(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        if let data = try? await item.loadTransferable(type: Data.self),
           let image = UIImage(data: data) {
            apply(image)
        }
    }

    private func apply(_ image: UIImage) {
        guard let data = ImageProcessing.jpegData(from: image) else { return }
        attachment = PhotoAttachment(image: image, jpegData: data)
    }
}

struct CameraCaptureView: UIViewControllerRepresentable {
    var onCapture: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        picker.allowsEditing = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraCaptureView

        init(parent: CameraCaptureView) {
            self.parent = parent
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                parent.onCapture(image)
            }
            parent.dismiss()
        }
    }
}

struct PhotoPreviewView: View {
    var image: UIImage?
    var urlString: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                } else if let urlString, let url = URL(string: urlString) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFit()
                        case .failure:
                            Text("無法載入照片").foregroundStyle(.white)
                        default:
                            ProgressView().tint(.white)
                        }
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                        .foregroundStyle(.white)
                }
            }
        }
    }
}

struct RemoteThumb: View {
    var urlString: String?
    var category: String
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(ClinicTheme.accentSoft)
            if let urlString, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        Image(systemName: ItemCategory.symbolName(for: category))
                            .foregroundStyle(ClinicTheme.accent)
                    }
                }
            } else {
                Image(systemName: ItemCategory.symbolName(for: category))
                    .foregroundStyle(ClinicTheme.accent)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
