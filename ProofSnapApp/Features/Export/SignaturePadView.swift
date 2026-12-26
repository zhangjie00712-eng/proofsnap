import SwiftUI

struct SignaturePadView: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (UIImage, String) -> Void

    @State private var strokes: [[CGPoint]] = []
    @State private var currentStroke: [CGPoint] = []
    @State private var signerName: String = ""
    @State private var canvasSize: CGSize = CGSize(width: 340, height: 210)

    private let canvasHeight: CGFloat = 210

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TextField(L10n.tr("signature.signerPlaceholder"), text: $signerName)
                    .textFieldStyle(.roundedBorder)

                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(AppColors.border, lineWidth: 1.5)
                        )

                    GeometryReader { geo in
                        Canvas { context, _ in
                            for stroke in strokes + [currentStroke] {
                                guard stroke.count > 1 else { continue }
                                var path = Path()
                                path.move(to: stroke[0])
                                for pt in stroke.dropFirst() {
                                    path.addLine(to: pt)
                                }
                                context.stroke(path, with: .color(AppColors.ink), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                            }
                        }
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    currentStroke.append(value.location)
                                }
                                .onEnded { _ in
                                    if !currentStroke.isEmpty {
                                        strokes.append(currentStroke)
                                        currentStroke = []
                                    }
                                }
                        )
                        .onAppear {
                            if geo.size.width > 1 && geo.size.height > 1 {
                                canvasSize = geo.size
                            }
                        }
                        .onChange(of: geo.size) { newSize in
                            if newSize.width > 1 && newSize.height > 1 {
                                canvasSize = newSize
                            }
                        }
                    }

                    if strokes.isEmpty && currentStroke.isEmpty {
                        Text(L10n.tr("signature.hint"))
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.inkSecondary.opacity(0.6))
                            .allowsHitTesting(false)
                    }
                }
                .frame(height: canvasHeight)

                HStack(spacing: 12) {
                    Button {
                        strokes.removeAll()
                        currentStroke.removeAll()
                    } label: {
                        Text(L10n.tr("common.clear"))
                    }
                    .buttonStyle(FieldSecondaryButtonStyle())

                    Button {
                        let rendered = renderSignatureImage(size: CGSize(width: 640, height: 220))
                        onSave(rendered, signerName)
                        dismiss()
                    } label: {
                        Text(L10n.tr("common.save"))
                    }
                    .buttonStyle(FieldPrimaryButtonStyle())
                    .disabled(strokes.isEmpty)
                }

                Spacer()
            }
            .padding(20)
            .background(AppColors.canvas.ignoresSafeArea())
            .navigationTitle(L10n.tr("signature.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.cancel")) { dismiss() }
                }
            }
        }
    }

    private func renderSignatureImage(size: CGSize) -> UIImage {
        let safeW = max(canvasSize.width, 1)
        let safeH = max(canvasSize.height, 1)
        let scaleX = size.width / safeW
        let scaleY = size.height / safeH
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            cg.setStrokeColor(UIColor(hexString: "#0F172A").cgColor)
            cg.setLineWidth(4)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)

            for stroke in strokes {
                guard let first = stroke.first else { continue }
                cg.move(to: CGPoint(x: first.x * scaleX, y: first.y * scaleY))
                for pt in stroke.dropFirst() {
                    cg.addLine(to: CGPoint(x: pt.x * scaleX, y: pt.y * scaleY))
                }
                cg.strokePath()
            }
        }
    }
}
