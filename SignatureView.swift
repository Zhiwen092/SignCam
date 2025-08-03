import SwiftUI

struct SignatureView: View {
    var photoPath: String
    var onSave: (UIImage) -> Void

    @Environment(\.presentationMode) var presentationMode
    @State private var currentDrawing: [CGPoint] = []
    @State private var drawings: [[CGPoint]] = []
    @State private var imageFrame: CGRect = .zero

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if let uiImage = UIImage(contentsOfFile: photoPath) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .overlay(
                            GeometryReader { geo in
                                Color.clear
                                    .onAppear {
                                        imageFrame = geo.frame(in: .global)
                                    }
                            }
                        )

                    // 历史签名：每一笔绘制彩虹渐变
                    ForEach(drawings, id: \.self) { drawing in
                        Path { path in
                            guard let first = drawing.first else { return }
                            path.move(to: first)
                            for point in drawing.dropFirst() {
                                path.addLine(to: point)
                            }
                        }
                        .stroke(
                            AngularGradient(
                                gradient: Gradient(colors: [.red, .orange, .yellow, .green, .blue, .purple, .red]),
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)
                        )
                    }

                    // 当前绘制中线条（也彩虹）
                    Path { path in
                        guard let first = currentDrawing.first else { return }
                        path.move(to: first)
                        for point in currentDrawing.dropFirst() {
                            path.addLine(to: point)
                        }
                    }
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: [.red, .orange, .yellow, .green, .blue, .purple, .red]),
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)
                    )

                    VStack {
                        Spacer()
                        HStack {
                            Button("Undo") {
                                if !drawings.isEmpty {
                                    drawings.removeLast()
                                }
                            }
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.orange)
                            .cornerRadius(10)

                            Button("Clear") {
                                drawings.removeAll()
                            }
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.red)
                            .cornerRadius(10)

                            Button("Save") {
                                if let uiImage = UIImage(contentsOfFile: photoPath) {
                                    let final = renderSignedImage(on: uiImage)
                                    onSave(final)
                                    presentationMode.wrappedValue.dismiss()
                                }
                            }
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(10)
                        }
                        .padding(.bottom, 30)

                        .foregroundColor(.white)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(10)
                        .padding(.bottom, 30)
                    }
                } else {
                    Text("无法加载图片")
                        .foregroundColor(.white)
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if imageFrame.contains(value.location) {
                            currentDrawing.append(value.location)
                        }
                    }
                    .onEnded { _ in
                        drawings.append(currentDrawing)
                        currentDrawing = []
                    }
            )
            .edgesIgnoringSafeArea(.all)
        }
    }

    func renderSignedImage(on baseImage: UIImage) -> UIImage {
        // ⚠️ 压缩输出尺寸，宽 1080，高度等比缩放
        let targetWidth: CGFloat = 1080
        let aspectRatio = baseImage.size.height / baseImage.size.width
        let renderSize = CGSize(width: targetWidth, height: targetWidth * aspectRatio)

        let renderer = UIGraphicsImageRenderer(size: renderSize)

        return renderer.image { ctx in
            // 将原图绘制为压缩尺寸
            baseImage.draw(in: CGRect(origin: .zero, size: renderSize))

            // 计算签名比例转换
            let scaleX = renderSize.width / imageFrame.width
            let scaleY = renderSize.height / imageFrame.height

            for drawing in drawings {
                let scaleX = renderSize.width / imageFrame.width
                ctx.cgContext.setLineWidth(6 * scaleX)
                ctx.cgContext.setLineCap(.round)
                ctx.cgContext.setLineJoin(.round)

                guard let first = drawing.first else { continue }

                ctx.cgContext.beginPath()
                ctx.cgContext.move(to: CGPoint(
                    x: (first.x - imageFrame.minX) * scaleX,
                    y: (first.y - imageFrame.minY) * scaleY
                ))

                for point in drawing.dropFirst() {
                    ctx.cgContext.addLine(to: CGPoint(
                        x: (point.x - imageFrame.minX) * scaleX,
                        y: (point.y - imageFrame.minY) * scaleY
                    ))
                }

                // 渐变无法用于 CGContext，随机颜色模拟彩虹感
                let color = UIColor(hue: CGFloat.random(in: 0...1), saturation: 1, brightness: 1, alpha: 1)
                ctx.cgContext.setStrokeColor(color.cgColor)
                ctx.cgContext.strokePath()
            }
        }
    }

}

