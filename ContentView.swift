import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import ImageIO

struct ContentView: View {
    @State private var photoPaths: [String] = []
    @State private var showCamera = false
    @State private var selectedPhoto: PhotoItem?

    var body: some View {
        NavigationView {
            VStack {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))]) {
                        ForEach(photoPaths.map { PhotoItem(id: $0, path: $0) }) { photo in
                            ZStack(alignment: .topTrailing) {
                                if let thumbnail = loadThumbnail(from: photo.path, maxDimension: 200) {
                                    Image(uiImage: thumbnail)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 100, height: 100)
                                        .clipped()
                                        .onTapGesture {
                                            selectedPhoto = photo
                                        }

                                    // 删除按钮
                                    Button(action: {
                                        deletePhoto(photo)
                                    }) {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.white)
                                            .background(Circle().fill(Color.red))
                                    }
                                    .offset(x: -5, y: 5)
                                }
                            }
                        }

                    }
                }

                Button(action: {
                    showCamera = true
                }) {
                    Image(systemName: "camera.circle.fill")
                        .resizable()
                        .frame(width: 64, height: 64)
                        .foregroundColor(.blue)
                        .padding()
                }
            }
            .navigationTitle("Signature Album")
        }
        .sheet(isPresented: $showCamera) {
            ImagePicker(sourceType: .camera) { path in
                photoPaths.append(path)
            }
        }
        .fullScreenCover(item: $selectedPhoto) { photo in
            SignatureView(photoPath: photo.path) { updatedImage in
                if let data = updatedImage.jpegData(compressionQuality: 0.9) {
                    try? data.write(to: URL(fileURLWithPath: photo.path))
                }
            }
        }
    }

    // ✅ 用 CGImageSource 缩略图避免内存爆炸
    func loadThumbnail(from path: String, maxDimension: CGFloat) -> UIImage? {
        guard let imageSource = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else {
            return nil
        }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]

        if let cgImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options as CFDictionary) {
            return UIImage(cgImage: cgImage)
        }

        return nil
    }
    func deletePhoto(_ photo: PhotoItem) {
        // 从路径数组中移除
        photoPaths.removeAll { $0 == photo.path }

        // 从磁盘删除
        try? FileManager.default.removeItem(atPath: photo.path)
    }

}

// ✅ 让 String 可以用于 fullScreenCover 的 item 参数
struct PhotoItem: Identifiable {
    let id: String
    let path: String
}

