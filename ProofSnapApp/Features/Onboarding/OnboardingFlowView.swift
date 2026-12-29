import SwiftUI

struct OnboardingFlowView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.dismiss) private var dismiss

    @State private var step: Int = 0
    @State private var selectedTrade: TradeCategory = .cleaning
    @State private var sliderPosition: Double = 0.5
    @State private var companyName: String = ""
    @State private var businessPhone: String = ""
    @State private var selectedProductID: String = StoreKitManager.annualID

    private let selectableTrades: [TradeCategory] = [
        .cleaning, .detailing, .landscaping, .handyman, .painting, .hvac
    ]

    var body: some View {
        ZStack {
            AppColors.canvas.ignoresSafeArea()

            VStack(spacing: 0) {
                // Progress Bar + Skip
                HStack(spacing: 12) {
                    if step > 0 {
                        Button {
                            withAnimation(.easeInOut(duration: 0.22)) {
                                step -= 1
                            }
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(AppColors.ink)
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(Color.white))
                                .overlay(Circle().stroke(AppColors.border, lineWidth: 1))
                        }
                    } else {
                        Color.clear.frame(width: 36, height: 36)
                    }

                    HStack(spacing: 6) {
                        ForEach(0..<4, id: \.self) { idx in
                            Capsule()
                                .fill(idx <= step ? AppColors.accent : AppColors.border)
                                .frame(height: 6)
                        }
                    }

                    if step < 3 {
                        Button(L10n.tr("onboarding.skip")) {
                            finishOnboarding(trySample: true)
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppColors.inkSecondary)
                    } else {
                        Color.clear.frame(width: 36, height: 36)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 10)

                ScrollView {
                    VStack(spacing: 20) {
                        switch step {
                        case 0: tradeStep
                        case 1: ghostDemoStep
                        case 2: brandPreviewStep
                        default: trialTimelineStep
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, step == 3 ? 16 : 28)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if step == 3 {
                trialStickyFooter
            }
        }
        .preferredColorScheme(.light)
        .onAppear {
            selectedTrade = env.brand.defaultTrade
            companyName = env.brand.companyName
            businessPhone = env.brand.phone
        }
    }

    // MARK: - Step 1: Trade Picker
    private var tradeStep: some View {
        VStack(spacing: 18) {
            VStack(spacing: 10) {
                BrandMarkBadge()
                    .padding(.bottom, 2)
                Text(L10n.tr("onboarding.s1Title"))
                    .font(.system(size: 27, weight: .heavy))
                    .foregroundColor(AppColors.ink)
                    .multilineTextAlignment(.center)
                Text(L10n.tr("onboarding.s1Sub"))
                    .font(.system(size: 14.5))
                    .foregroundColor(AppColors.inkSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 4)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(selectableTrades) { trade in
                    let isSelected = selectedTrade == trade
                    Button {
                        Haptics.selection()
                        selectedTrade = trade
                    } label: {
                        VStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(isSelected ? AppColors.accent : AppColors.canvas)
                                    .frame(width: 54, height: 54)
                                Image(systemName: trade.sfSymbolName)
                                    .font(.system(size: 23, weight: .bold))
                                    .foregroundColor(isSelected ? .white : AppColors.accent)
                            }
                            Text(L10n.tr(trade.localizationKey))
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(AppColors.ink)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(isSelected ? Color(hex: "#FFF7ED") : Color.white)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(isSelected ? AppColors.accent : AppColors.border, lineWidth: isSelected ? 2.2 : 1)
                        )
                        .shadow(color: isSelected ? AppColors.accent.opacity(0.14) : Color.black.opacity(0.025), radius: isSelected ? 10 : 4, x: 0, y: isSelected ? 4 : 2)
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                Haptics.impact(.light)
                env.selectDefaultTrade(selectedTrade)
                withAnimation(.easeInOut(duration: 0.22)) {
                    step = 1
                }
            } label: {
                Text(L10n.tr("onboarding.continue"))
            }
            .buttonStyle(FieldPrimaryButtonStyle())
            .padding(.top, 6)
        }
    }

    // MARK: - Step 2: Interactive Ghost-Alignment Slider Demo
    private var demoPairNames: (before: String, after: String) {
        switch selectedTrade {
        case .detailing: return ("SampleCarBefore", "SampleCarAfter")
        default: return ("SampleKitchenBefore", "SampleKitchenAfter")
        }
    }

    private var ghostDemoStep: some View {
        let names = demoPairNames
        let beforeImg = UIImage(named: names.before) ?? UIImage(named: "SampleKitchenBefore")
        let afterImg = UIImage(named: names.after) ?? UIImage(named: "SampleKitchenAfter")

        return VStack(spacing: 18) {
            VStack(spacing: 8) {
                Text(L10n.tr("onboarding.s2Title"))
                    .font(.system(size: 27, weight: .heavy))
                    .foregroundColor(AppColors.ink)
                    .multilineTextAlignment(.center)
                Text(L10n.tr("onboarding.s2Sub"))
                    .font(.system(size: 15))
                    .foregroundColor(AppColors.inkSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 8)

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let splitX = w * sliderPosition

                ZStack {
                    if let afterImg = afterImg {
                        Image(uiImage: afterImg)
                            .resizable()
                            .scaledToFill()
                            .frame(width: w, height: h)
                            .clipped()
                    } else {
                        Color(hex: "#1E293B")
                    }

                    if let beforeImg = beforeImg {
                        Image(uiImage: beforeImg)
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
                    }

                    // Corner badges
                    VStack {
                        HStack {
                            Text(L10n.tr("badge.before"))
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundColor(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(AppColors.beforeBadge.opacity(0.9)))
                            Spacer()
                            Text(L10n.tr("badge.after"))
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundColor(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(AppColors.afterBadge.opacity(0.95)))
                        }
                        .padding(14)
                        Spacer()
                    }

                    // Divider + Knob
                    Rectangle()
                        .fill(Color.white)
                        .frame(width: 3, height: h)
                        .position(x: splitX, y: h / 2)
                        .shadow(radius: 4)

                    Circle()
                        .fill(Color.white)
                        .frame(width: 44, height: 44)
                        .overlay(Circle().stroke(AppColors.accent, lineWidth: 3))
                        .overlay(
                            Image(systemName: "arrow.left.and.right")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(AppColors.accent)
                        )
                        .position(x: splitX, y: h / 2)
                        .shadow(radius: 6)
                }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            sliderPosition = min(max(value.location.x / max(w, 1), 0.05), 0.95)
                        }
                )
            }
            .frame(height: 360)
            .shadow(color: Color.black.opacity(0.12), radius: 14, y: 6)

            Label(L10n.tr("onboarding.dragHint"), systemImage: "hand.draw.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AppColors.inkSecondary)

            Button {
                withAnimation(.easeInOut(duration: 0.22)) {
                    step = 2
                }
            } label: {
                Text(L10n.tr("onboarding.continue"))
            }
            .buttonStyle(FieldPrimaryButtonStyle())
        }
    }

    // MARK: - Step 3: Brand Endowment Preview
    private var brandPreviewStep: some View {
        let displayBusiness = companyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? L10n.tr("onboarding.sampleBusiness")
            : companyName
        let displayPhone = businessPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "(555) 123-4567"
            : businessPhone

        return VStack(spacing: 18) {
            VStack(spacing: 8) {
                Text(L10n.tr("onboarding.s3Title"))
                    .font(.system(size: 27, weight: .heavy))
                    .foregroundColor(AppColors.ink)
                    .multilineTextAlignment(.center)
                Text(L10n.tr("onboarding.s3Sub"))
                    .font(.system(size: 15))
                    .foregroundColor(AppColors.inkSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 8)

            // Live Mini PDF Preview Card
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(AppColors.ink)
                        .frame(width: 44, height: 44)
                        .overlay(
                            Text(String(displayBusiness.prefix(1)).uppercased())
                                .font(.system(size: 20, weight: .black))
                                .foregroundColor(.white)
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(displayBusiness)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(AppColors.ink)
                            .lineLimit(1)
                        Text(displayPhone)
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundColor(AppColors.inkSecondary)
                    }
                    Spacer()
                    Text("SA-2026-0001")
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundColor(AppColors.accent)
                }
                Rectangle().fill(AppColors.accent).frame(height: 3)
                HStack(spacing: 8) {
                    miniSlot(imageName: demoPairNames.before, badge: L10n.tr("badge.before"), color: AppColors.beforeBadge)
                    miniSlot(imageName: demoPairNames.after, badge: L10n.tr("badge.after"), color: AppColors.afterBadge)
                }
                HStack {
                    Text(L10n.tr("onboarding.previewClean"))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(AppColors.verified)
                    Spacer()
                    Text(ExportFormatting.formatMoney(Decimal(185), currencyCode: env.brand.defaultCurrencyCode))
                        .font(.system(size: 16, weight: .heavy).monospacedDigit())
                        .foregroundColor(AppColors.ink)
                }
            }
            .fieldCard(padding: 16)

            VStack(spacing: 12) {
                TextField(L10n.tr("settings.companyName"), text: $companyName)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.border, lineWidth: 1))
                TextField(L10n.tr("settings.phone"), text: $businessPhone)
                    .keyboardType(.phonePad)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.border, lineWidth: 1))
            }

            Button {
                env.brand.companyName = companyName.trimmingCharacters(in: .whitespacesAndNewlines)
                env.brand.phone = businessPhone.trimmingCharacters(in: .whitespacesAndNewlines)
                env.persist()
                withAnimation(.easeInOut(duration: 0.22)) {
                    step = 3
                }
            } label: {
                Text(L10n.tr("onboarding.continue"))
            }
            .buttonStyle(FieldPrimaryButtonStyle())
        }
    }

    private func miniSlot(imageName: String, badge: String, color: Color) -> some View {
        ZStack(alignment: .topLeading) {
            if let img = UIImage(named: imageName) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 118)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 10)
                    .fill(AppColors.canvas)
                    .frame(height: 118)
            }
            Text(badge)
                .font(.system(size: 9, weight: .heavy))
                .foregroundColor(.white)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Capsule().fill(color))
                .padding(6)
        }
    }

    // MARK: - Step 4: Honest Trial Timeline Paywall
    private var showOnboardingTrial: Bool {
        selectedProductID == StoreKitManager.annualID && env.storeKit.isEligibleForAnnualTrial
    }

    private var trialTimelineStep: some View {
        let annualPrice = env.storeKit.displayPrice(for: StoreKitManager.annualID, fallback: "$39.99")
        let annualMonthlyEquiv = env.storeKit.monthlyEquivalentPrice(for: StoreKitManager.annualID, fallback: "$3.33")

        return VStack(spacing: 16) {
            VStack(spacing: 8) {
                Text(L10n.tr("onboarding.s4Title"))
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundColor(AppColors.ink)
                    .multilineTextAlignment(.center)
                Text(L10n.tr("paywall.roiLine"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppColors.verified)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(AppColors.verified.opacity(0.12)))
            }
            .padding(.top, 2)

            VStack(spacing: 10) {
                compactPlanButton(
                    id: StoreKitManager.annualID,
                    title: L10n.tr("paywall.planAnnual"),
                    sub: env.storeKit.isEligibleForAnnualTrial
                        ? L10n.format("paywall.planAnnualEquivFormat", annualMonthlyEquiv)
                        : L10n.format("paywall.planAnnualEquivNoTrialFormat", annualMonthlyEquiv),
                    price: annualPrice,
                    period: L10n.tr("paywall.perYear"),
                    badge: L10n.tr("paywall.bestValue")
                )
                compactPlanButton(
                    id: StoreKitManager.monthlyID,
                    title: L10n.tr("paywall.planMonthly"),
                    sub: L10n.tr("paywall.planMonthlySub"),
                    price: env.storeKit.displayPrice(for: StoreKitManager.monthlyID, fallback: "$6.99"),
                    period: L10n.tr("paywall.perMonth"),
                    badge: nil
                )
                compactPlanButton(
                    id: StoreKitManager.lifetimeID,
                    title: L10n.tr("paywall.planLifetime"),
                    sub: L10n.tr("paywall.planLifetimeSub"),
                    price: env.storeKit.displayPrice(for: StoreKitManager.lifetimeID, fallback: "$69.99"),
                    period: L10n.tr("paywall.oneTime"),
                    badge: L10n.tr("paywall.noSubscription")
                )
            }

            if env.storeKit.isEligibleForAnnualTrial {
                TrialTimelineCard(annualPrice: annualPrice)
            }

            Text(L10n.tr("paywall.legalDisclosure"))
                .font(.system(size: 10))
                .foregroundColor(AppColors.inkSecondary.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 4)
        }
    }

    private var trialStickyFooter: some View {
        VStack(spacing: 6) {
            Button {
                Task {
                    let success = await env.storeKit.purchase(productID: selectedProductID)
                    if success {
                        Haptics.success()
                        finishOnboarding(trySample: true)
                    }
                }
            } label: {
                if env.storeKit.isPurchasing {
                    ProgressView().tint(.white)
                } else {
                    Text(showOnboardingTrial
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

            Button {
                finishOnboarding(trySample: true)
            } label: {
                Text(L10n.tr("onboarding.startFree"))
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundColor(AppColors.inkSecondary)
                    .padding(.vertical, 4)
            }

            HStack(spacing: 14) {
                Button(L10n.tr("paywall.restore")) {
                    Task {
                        await env.storeKit.restorePurchases()
                        if env.isPro { finishOnboarding(trySample: true) }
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

    private func compactPlanButton(
        id: String,
        title: String,
        sub: String,
        price: String,
        period: String,
        badge: String?
    ) -> some View {
        let selected = selectedProductID == id
        return Button {
            Haptics.selection()
            selectedProductID = id
        } label: {
            HStack(spacing: 10) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundColor(selected ? AppColors.accent : AppColors.border)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(AppColors.ink)
                        if let badge = badge {
                            Text(badge)
                                .font(.system(size: 9.5, weight: .heavy))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(AppColors.accent))
                        }
                    }
                    Text(sub)
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.inkSecondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text(price)
                        .font(.system(size: 17, weight: .heavy).monospacedDigit())
                        .foregroundColor(AppColors.ink)
                    Text(period)
                        .font(.system(size: 11))
                        .foregroundColor(AppColors.inkSecondary)
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(selected ? Color(hex: "#FFF7ED") : Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(selected ? AppColors.accent : AppColors.border, lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(.plain)
    }

    private func finishOnboarding(trySample: Bool) {
        if trySample && env.jobs.isEmpty {
            _ = env.loadSampleJob()
        }
        env.completeOnboarding()
        dismiss()
    }
}

struct TrialTimelineCard: View {
    var annualPrice: String = "$39.99"

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            timelineRow(
                icon: "lock.open.fill",
                tint: AppColors.verified,
                title: L10n.tr("paywall.tlToday"),
                detail: L10n.tr("paywall.tlTodaySub")
            )
            timelineRow(
                icon: "bell.badge.fill",
                tint: Color(hex: "#2563EB"),
                title: L10n.tr("paywall.tlDay5"),
                detail: L10n.tr("paywall.tlDay5Sub")
            )
            timelineRow(
                icon: "star.circle.fill",
                tint: AppColors.accent,
                title: L10n.tr("paywall.tlDay7"),
                detail: L10n.format("paywall.tlDay7SubFormat", annualPrice)
            )
        }
        .fieldCard(padding: 16)
    }

    private func timelineRow(icon: String, tint: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(tint)
                .frame(width: 32, height: 32)
                .background(Circle().fill(tint.opacity(0.12)))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(AppColors.ink)
                Text(detail)
                    .font(.system(size: 12.5))
                    .foregroundColor(AppColors.inkSecondary)
            }
            Spacer()
        }
    }
}
