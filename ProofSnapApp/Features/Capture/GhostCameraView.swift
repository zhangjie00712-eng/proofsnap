import AVFoundation
import PhotosUI
import SwiftUI
import UIKit

struct GhostCameraView: View {
    @Environment(\.dismiss) private var dismiss

    let side: PhotoSide
    let ghostBeforeImage: UIImage?
    let onCaptured: (UIImage) -> Void

    @AppStorage("snapafter.seenGhostHint") private var hasSeenGhostHint: Bool = false
    @StateObject private var controller = CameraSessionController()
    @State private var ghostEnabled: Bool = true
    @State private var ghostOpacity: Double = 0.35
    @State private var flashEnabled: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil

    var body: some View {
        ZStack {
            AppColors.cameraChrome.ignoresSafeArea()

            if controller.hasCameraHardware {
                CameraPreviewRepresentable(session: controller.session)
                    .ignoresSafeArea()
            } else {
                // Clean Simulator / No-Camera / Permission-Denied Fallback
                VStack(spacing: 16) {
                    Image(systemName: controller.permissionDenied ? "camera.fill.badge.ellipsis" : "camera.metering.unknown")
                        .font(.system(size: 52))
                        .foregroundColor(.white.opacity(0.65))
                    Text(controller.permissionDenied ? L10n.tr("camera.permissionDenied") : L10n.tr("camera.noHardware"))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 36)
                    if controller.permissionDenied {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            Label(L10n.tr("camera.openSettings"), systemImage: "gearshape.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(AppColors.ink)
                                .padding(.horizontal, 22)
                                .padding(.vertical, 12)
                                .background(Capsule().fill(Color.white))
                        }
                    }
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Label(L10n.tr("camera.importLibrary"), systemImage: "photo.on.rectangle")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(AppColors.accent))
                    }
                }
            }

            // Ghost Overlay for matching exact Before framing
            if side == .after, let ghost = ghostBeforeImage, ghostEnabled {
                Image(uiImage: ghost)
                    .resizable()
                    .scaledToFill()
                    .opacity(ghostOpacity)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            // Top Chrome
            VStack {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color.black.opacity(0.55)))
                    }

                    Spacer()

                    Text(side == .before ? L10n.tr("badge.before") : L10n.tr("badge.after"))
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(side == .before ? AppColors.beforeBadge : AppColors.afterBadge))

                    Spacer()

                    Button {
                        flashEnabled.toggle()
                    } label: {
                        Image(systemName: flashEnabled ? "bolt.fill" : "bolt.slash.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(flashEnabled ? .yellow : .white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color.black.opacity(0.55)))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                if side == .after && ghostBeforeImage != nil && ghostEnabled && !hasSeenGhostHint {
                    Button {
                        withAnimation(.easeOut(duration: 0.18)) {
                            hasSeenGhostHint = true
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Color(hex: "#FDBA74"))
                            Text(L10n.tr("camera.ghostFirstHint"))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.black.opacity(0.68)))
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                }

                Spacer()

                // Ghost Overlay Controls (only when capturing After with a Before image)
                if side == .after && ghostBeforeImage != nil {
                    HStack(spacing: 12) {
                        Button {
                            ghostEnabled.toggle()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: ghostEnabled ? "eye.fill" : "eye.slash.fill")
                                Text(L10n.tr("camera.ghostOverlay"))
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(ghostEnabled ? AppColors.accent : Color.white.opacity(0.2)))
                        }
                        Slider(value: $ghostOpacity, in: 0.1...0.7)
                            .tint(AppColors.accent)
                            .disabled(!ghostEnabled)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.black.opacity(0.62))
                    )
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }

                // Shutter Bar
                HStack {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 54, height: 54)
                            .background(Circle().fill(Color.white.opacity(0.18)))
                    }

                    Spacer()

                    Button {
                        Haptics.impact(.medium)
                        if side == .after && ghostBeforeImage != nil {
                            hasSeenGhostHint = true
                        }
                        if controller.hasCameraHardware {
                            controller.capturePhoto(flash: flashEnabled) { img in
                                onCaptured(img)
                                dismiss()
                            }
                        } else {
                            // Simulator quick-capture creates a labeled placeholder photo
                            let fallback = Self.simulatorSnapshot(side: side)
                            onCaptured(fallback)
                            dismiss()
                        }
                    } label: {
                        ZStack {
                            Circle()
                                .stroke(Color.white, lineWidth: 5)
                                .frame(width: 78, height: 78)
                            Circle()
                                .fill(side == .before ? Color.white : AppColors.accent)
                                .frame(width: 64, height: 64)
                        }
                    }

                    Spacer()

                    Color.clear.frame(width: 54, height: 54)
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            controller.start()
        }
        .onDisappear {
            controller.stop()
        }
        .onChange(of: selectedPhotoItem) { newItem in
            guard let item = newItem else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    onCaptured(img)
                    dismiss()
                }
            }
        }
    }

    private static func simulatorSnapshot(side: PhotoSide) -> UIImage {
        let size = CGSize(width: 1080, height: 1350)
        return UIGraphicsImageRenderer(size: size).image { _ in
            (side == .before ? UIColor(hexString: "#475569") : UIColor(hexString: "#0EA5E9")).setFill()
            UIRectFill(CGRect(origin: .zero, size: size))
            let title = side == .before ? "SIMULATOR BEFORE" : "SIMULATOR AFTER"
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 48, weight: .heavy),
                .foregroundColor: UIColor.white
            ]
            let s = (title as NSString).size(withAttributes: attrs)
            (title as NSString).draw(at: CGPoint(x: (size.width - s.width) / 2, y: (size.height - s.height) / 2), withAttributes: attrs)
        }
    }
}

final class CameraSessionController: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()
    @Published var hasCameraHardware: Bool = false
    @Published var permissionDenied: Bool = false

    private let photoOutput = AVCapturePhotoOutput()
    private var captureCompletion: ((UIImage) -> Void)?
    private var isConfigured = false

    override init() {
        super.init()
        configureWithPermission()
    }

    private func configureWithPermission() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            permissionDenied = false
            configureIfPossible()
        case .notDetermined:
            guard AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil else {
                hasCameraHardware = false
                return
            }
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    if granted {
                        self.permissionDenied = false
                        self.configureIfPossible()
                        self.start()
                    } else {
                        self.permissionDenied = true
                        self.hasCameraHardware = false
                    }
                }
            }
        case .denied, .restricted:
            permissionDenied = true
            hasCameraHardware = false
        @unknown default:
            permissionDenied = true
            hasCameraHardware = false
        }
    }

    private func configureIfPossible() {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            hasCameraHardware = false
            return
        }
        hasCameraHardware = true
        guard !isConfigured else { return }

        session.beginConfiguration()
        session.sessionPreset = .photo
        if let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) {
            session.addInput(input)
        }
        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
        }
        session.commitConfiguration()
        isConfigured = true
    }

    func start() {
        guard hasCameraHardware, !session.isRunning else { return }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.startRunning()
        }
    }

    func stop() {
        guard hasCameraHardware, session.isRunning else { return }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.stopRunning()
        }
    }

    func capturePhoto(flash: Bool, completion: @escaping (UIImage) -> Void) {
        self.captureCompletion = completion
        let settings = AVCapturePhotoSettings()
        if photoOutput.supportedFlashModes.contains(flash ? .on : .off) {
            settings.flashMode = flash ? .on : .off
        }
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else { return }
        DispatchQueue.main.async { [weak self] in
            self?.captureCompletion?(image.normalizedUp())
            self?.captureCompletion = nil
        }
    }
}

struct CameraPreviewRepresentable: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {}

    final class PreviewUIView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
