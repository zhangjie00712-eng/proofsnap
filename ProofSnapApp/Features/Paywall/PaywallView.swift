import SwiftUI

struct PaywallView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.dismiss) private var dismiss

    let trigger: ProFeature

    @State private var selectedProductID: String = StoreKitManager.annualID

    private var annualPrice: String {
        env.storeKit.displayPrice(for: StoreKitManager.annualID, fallback: "$39.99")
    }

    private var annualMonthlyEquiv: String {
        env.storeKit.monthlyEquivalentPrice(for: StoreKitManager.annualID, fallback: "$3.33")
    }

    private var showAnnualTrial: Bool {
        selectedProductID == StoreKitManager.annualID && env.storeKit.isEligibleForAnnualTrial
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Compact Header
                    VStack(spacing: 8) {
                        BrandMarkBadge(compact: true)

                        Text(L10n.tr(trigger.headlineKey))
                            .font(.system(size: 23, weight: .heavy))
                            .foregroundColor(AppColors.ink)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(L10n.tr("paywall.roiLine"))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(AppColors.verified)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(AppColors.verified.opacity(0.12)))
                    }
                    .padding(.top, 4)

                    // Pricing Plans right near the top for instant clarity
                    VStack(spacing: 10) {
                        planCard(
                            id: StoreKitManager.annualID,
                            title: L10n.tr("paywall.planAnnual"),
                            subtitle: env.storeKit.isEligibleForAnnualTrial
                                ? L10n.format("paywall.planAnnualEquivFormat", annualMonthlyEquiv)
                                : L10n.format("paywall.planAnnualEquivNoTrialFormat", annualMonthlyEquiv),
                            price: annualPrice,
                            period: L10n.tr("paywall.perYear"),
                            badge: L10n.tr("paywall.bestValue")
                        )

                        planCard(
                            id: StoreKitManager.monthlyID,
                            title: L10n.tr("paywall.planMonthly"),
                            subtitle: L10n.tr("paywall.planMonthlySub"),
                            price: env.storeKit.displayPrice(for: StoreKitManager.monthlyID, fallback: "$6.99"),
                            period: L10n.tr("paywall.perMonth"),
                            badge: nil
                        )

                        planCard(
                            id: StoreKitManager.lifetimeID,
                            title: L10n.tr("paywall.planLifetime"),
                            subtitle: L10n.tr("paywall.planLifetimeSub"),
                            price: env.storeKit.displayPrice(for: StoreKitManager.lifetimeID, fallback: "$69.99"),
                            period: L10n.tr("paywall.oneTime"),
                            badge: L10n.tr("paywall.noSubscription")
                        )
                    }

                    if showAnnualTrial {
                        TrialTimelineCard(annualPrice: annualPrice)
                    }

                    // Benefit List
                    VStack(alignment: .leading, spacing: 11) {
                        ForEach(ProFeature.allCases) { feature in
                            HStack(spacing: 12) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(feature == trigger ? AppColors.accent : AppColors.verified)
                                    .font(.system(size: 17))
                                Text(L10n.tr(feature.localizationKey))
                                    .font(.system(size: 14.5, weight: feature == trigger ? .bold : .medium))
                                    .foregroundColor(AppColors.ink)
                                Spacer()
                            }
                        }
                    }
                    .fieldCard()

                    if let status = env.storeKit.statusMessage {
                        Text(status)
                            .font(.system(size: 13))
                            .foregroundColor(AppColors.inkSecondary)
                            .multilineTextAlignment(.center)
                    }

                    Text(L10n.tr("paywall.legalDisclosure"))
                        .font(.system(size: 10.5))
                        .foregroundColor(AppColors.inkSecondary.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 6)
                        .padding(.bottom, 8)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
            .background(AppColors.canvas.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                stickyFooter
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(AppColors.inkSecondary.opacity(0.6))
                    }
                }
            }
        }
        .preferredColorScheme(.light)
    }

    private var stickyFooter: some View {
        VStack(spacing: 8) {
            Button {
                Task {
                    let success = await env.storeKit.purchase(productID: selectedProductID)
                    if success {
                        Haptics.success()
                        dismiss()
                    }
                }
            } label: {
                if env.storeKit.isPurchasing {
                    ProgressView().tint(.white)
                } else {
                    Text(showAnnualTrial
                         ? L10n.tr("paywall.ctaTrial")
                         : L10n.tr("paywall.ctaContinue"))
                }
            }
            .buttonStyle(FieldPrimaryButtonStyle())
            .disabled(env.storeKit.isPurchasing)

            HStack(spacing: 5) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 11.5))
                    .foregroundColor(AppColors.verified)
                Text(L10n.tr("paywall.cancelAnytime"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(AppColors.inkSecondary)
            }

            HStack(spacing: 14) {
                Button(L10n.tr("paywall.restore")) {
                    Task {
                        await env.storeKit.restorePurchases()
                        if env.isPro {
                            Haptics.success()
                            dismiss()
                        }
                    }
                }
                Text("•").foregroundColor(AppColors.border)
                Link(L10n.tr("paywall.terms"), destination: AppLinks.termsOfUseURL)
                Text("•").foregroundColor(AppColors.border)
                Link(L10n.tr("paywall.privacy"), destination: AppLinks.privacyPolicyURL)
            }
            .font(.system(size: 11.5, weight: .medium))
            .foregroundColor(AppColors.inkSecondary)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background(Color.white)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)
        }
        .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: -4)
    }

    private func planCard(
        id: String,
        title: String,
        subtitle: String,
        price: String,
        period: String,
        badge: String?
    ) -> some View {
        let isSelected = selectedProductID == id
        return Button {
            Haptics.selection()
            selectedProductID = id
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(isSelected ? AppColors.accent : AppColors.border)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(AppColors.ink)
                        if let badge = badge {
                            Text(badge)
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(AppColors.accent))
                        }
                    }
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.inkSecondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 1) {
                    Text(price)
                        .font(.system(size: 18, weight: .heavy).monospacedDigit())
                        .foregroundColor(AppColors.ink)
                    Text(period)
                        .font(.system(size: 11))
                        .foregroundColor(AppColors.inkSecondary)
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isSelected ? Color(hex: "#FFF7ED") : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isSelected ? AppColors.accent : AppColors.border, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}
