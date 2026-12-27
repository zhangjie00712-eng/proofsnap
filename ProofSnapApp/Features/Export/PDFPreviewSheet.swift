import PDFKit
import SwiftUI

struct PDFPreviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    let pdfURL: URL
    let shareMessage: String
    let onShared: () -> Void
    var upsellBannerText: String? = nil
    var onTapUpgrade: (() -> Void)? = nil

    @State private var showingShare = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PDFKitRepresentable(url: pdfURL)
                    .ignoresSafeArea(edges: upsellBannerText == nil ? .bottom : [])

                if let banner = upsellBannerText, let onTapUpgrade = onTapUpgrade {
                    Button {
                        Haptics.selection()
                        onTapUpgrade()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 16, weight: .bold))
                            Text(banner)
                                .font(.system(size: 14, weight: .bold))
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 14)
                        .background(AppColors.accent)
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle(L10n.tr("export.previewTitle"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L10n.tr("common.done")) {
                            dismiss()
                        }
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            showingShare = true
                            onShared()
                        } label: {
                            Label(L10n.tr("export.shareShort"), systemImage: "square.and.arrow.up")
                                .fontWeight(.bold)
                        }
                    }
                }
                .sheet(isPresented: $showingShare) {
                    ShareSheet(activityItems: [pdfURL, shareMessage])
                }
        }
    }
}

struct PDFKitRepresentable: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.backgroundColor = UIColor(hexString: "#E2E8F0")
        view.document = PDFDocument(url: url)
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document?.documentURL != url {
            uiView.document = PDFDocument(url: url)
        }
    }
}
