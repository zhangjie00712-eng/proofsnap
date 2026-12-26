import SwiftUI

struct BeforeAfterSliderView: View {
    @Environment(\.dismiss) private var dismiss

    let areaTitle: String
    let beforeImage: UIImage
    let afterImage: UIImage
    let brand: BrandProfile

    @State private var sliderPosition: Double = 0.5
    @State private var shareItems: [Any] = []
    @State private var showingShare = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.cameraChrome.ignoresSafeArea()

                VStack(spacing: 16) {
                    GeometryReader { geo in
                        let w = geo.size.width
                        let h = geo.size.height
                        let splitX = w * sliderPosition

                        ZStack {
                            Image(uiImage: afterImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: w, height: h)
                                .clipped()

                            Image(uiImage: beforeImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: w, height: h)
                                .clipped()
                                .mask(
                                    HStack(spacing: 0) {
                                        Rectangle().frame(width: max(0, splitX))
                                        Spacer(minLength: 0)
                                    }
                                )

                            VStack {
                                HStack {
                                    Text(L10n.tr("badge.before"))
                                        .font(.system(size: 12, weight: .heavy))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(AppColors.beforeBadge.opacity(0.9)))
                                    Spacer()
                                    Text(L10n.tr("badge.after"))
                                        .font(.system(size: 12, weight: .heavy))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(AppColors.afterBadge.opacity(0.95)))
                                }
                                .padding(16)
                                Spacer()
                            }

                            Rectangle()
                                .fill(Color.white)
                                .frame(width: 3, height: h)
                                .position(x: splitX, y: h / 2)
                                .shadow(radius: 4)

                            Circle()
                                .fill(Color.white)
                                .frame(width: 52, height: 52)
                                .overlay(Circle().stroke(AppColors.accent, lineWidth: 3.5))
                                .overlay(
                                    Image(systemName: "arrow.left.and.right")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(AppColors.accent)
                                )
                                .position(x: splitX, y: h / 2)
                                .shadow(radius: 8)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    sliderPosition = min(max(value.location.x / max(w, 1), 0.04), 0.96)
                                }
                        )
                    }
                    .padding(.horizontal, 14)

                    Label(L10n.tr("onboarding.dragHint"), systemImage: "hand.draw.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))
                        .padding(.bottom, 12)
                }
                .padding(.top, 8)
            }
            .navigationTitle(areaTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.done")) { dismiss() }
                        .foregroundColor(.white)
                        .fontWeight(.semibold)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        shareItems = [beforeImage, afterImage]
                        showingShare = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundColor(AppColors.accent)
                    }
                }
            }
            .sheet(isPresented: $showingShare) {
                ShareSheet(activityItems: shareItems)
            }
        }
    }
}
