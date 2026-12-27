import SwiftUI

struct PhotoMarkupView: View {
    @Environment(\.dismiss) private var dismiss

    let image: UIImage
    let initialAnnotations: [PhotoAnnotation]
    let onSave: ([PhotoAnnotation]) -> Void

    @State private var annotations: [PhotoAnnotation] = []
    @State private var selectedShape: AnnotationShape = .circle
    @State private var selectedColorHex: String = "#DC2626"
    @State private var dragStart: CGPoint? = nil
    @State private var dragCurrent: CGPoint? = nil

    private let colorOptions = ["#DC2626", "#EA580C", "#EAB308"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                ZStack {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(image.size, contentMode: .fit)
                        .overlay(
                            GeometryReader { imgGeo in
                                let imgSize = imgGeo.size
                                Canvas { context, size in
                                    for item in annotations {
                                        draw(item, in: &context, size: size)
                                    }
                                    if let start = dragStart, let current = dragCurrent {
                                        let temp = PhotoAnnotation(
                                            shape: selectedShape,
                                            start: NormalizedPoint(x: start.x / max(size.width, 1), y: start.y / max(size.height, 1)),
                                            end: NormalizedPoint(x: current.x / max(size.width, 1), y: current.y / max(size.height, 1)),
                                            colorHex: selectedColorHex
                                        )
                                        draw(temp, in: &context, size: size)
                                    }
                                }
                                .contentShape(Rectangle())
                                .gesture(
                                    DragGesture(minimumDistance: 4)
                                        .onChanged { value in
                                            if dragStart == nil { dragStart = value.startLocation }
                                            dragCurrent = value.location
                                        }
                                        .onEnded { value in
                                            let s = value.startLocation
                                            let e = value.location
                                            let item = PhotoAnnotation(
                                                shape: selectedShape,
                                                start: NormalizedPoint(x: s.x / max(imgSize.width, 1), y: s.y / max(imgSize.height, 1)),
                                                end: NormalizedPoint(x: e.x / max(imgSize.width, 1), y: e.y / max(imgSize.height, 1)),
                                                colorHex: selectedColorHex
                                            )
                                            annotations.append(item)
                                            dragStart = nil
                                            dragCurrent = nil
                                            Haptics.impact(.light)
                                        }
                                )
                            }
                        )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)

                // Tool Controls
                HStack(spacing: 16) {
                    Picker("", selection: $selectedShape) {
                        Label(L10n.tr("markup.circle"), systemImage: "circle").tag(AnnotationShape.circle)
                        Label(L10n.tr("markup.arrow"), systemImage: "arrow.up.right").tag(AnnotationShape.arrow)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 180)
                    .onChange(of: selectedShape) { _ in Haptics.selection() }

                    HStack(spacing: 10) {
                        ForEach(colorOptions, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 28, height: 28)
                                .overlay(
                                    Circle()
                                        .stroke(Color.white, lineWidth: selectedColorHex == hex ? 3 : 0)
                                )
                                .onTapGesture {
                                    Haptics.selection()
                                    selectedColorHex = hex
                                }
                        }
                    }

                    Spacer()

                    Button {
                        if !annotations.isEmpty { annotations.removeLast() }
                    } label: {
                        Image(systemName: "arrow.uturn.backward.circle.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.white)
                    }
                    .disabled(annotations.isEmpty)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .background(AppColors.cameraChrome.ignoresSafeArea())
            .navigationTitle(L10n.tr("markup.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.cancel")) { dismiss() }
                        .foregroundColor(.white)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.tr("common.save")) {
                        onSave(annotations)
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundColor(AppColors.accent)
                }
            }
            .onAppear {
                annotations = initialAnnotations
            }
        }
    }

    private func draw(_ item: PhotoAnnotation, in context: inout GraphicsContext, size: CGSize) {
        let start = CGPoint(x: item.start.x * size.width, y: item.start.y * size.height)
        let end = CGPoint(x: item.end.x * size.width, y: item.end.y * size.height)
        let color = Color(hex: item.colorHex)

        switch item.shape {
        case .circle:
            let rect = CGRect(
                x: min(start.x, end.x),
                y: min(start.y, end.y),
                width: abs(end.x - start.x),
                height: abs(end.y - start.y)
            )
            context.stroke(Path(ellipseIn: rect), with: .color(color), lineWidth: 4)

        case .arrow:
            var path = Path()
            path.move(to: start)
            path.addLine(to: end)
            let angle = atan2(end.y - start.y, end.x - start.x)
            let len: CGFloat = 18
            path.move(to: end)
            path.addLine(to: CGPoint(x: end.x - len * cos(angle - .pi / 6), y: end.y - len * sin(angle - .pi / 6)))
            path.move(to: end)
            path.addLine(to: CGPoint(x: end.x - len * cos(angle + .pi / 6), y: end.y - len * sin(angle + .pi / 6)))
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
        }
    }
}
