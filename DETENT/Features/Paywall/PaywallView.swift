import SwiftUI
import StoreKit
struct PaywallView: View {
    let palette: HardwareThemePalette
    let context: PaywallTriggerContext
    let billing: StoreKitBillingManager
    let onDismiss: () -> Void
    let onUnlocked: () -> Void

    @State private var selectedPlan: PaywallPlanChoice = .annual
    @State private var isPurchasing: Bool = false
    @State private var statusBanner: String?

    init(
        palette: HardwareThemePalette,
        context: PaywallTriggerContext,
        billing: StoreKitBillingManager,
        onDismiss: @escaping () -> Void,
        onUnlocked: @escaping () -> Void
    ) {
        self.palette = palette
        self.context = context
        self.billing = billing
        self.onDismiss = onDismiss
        self.onUnlocked = onUnlocked
    }

    private func displayPrice(for plan: PaywallPlanChoice, fallback: String) -> String {
        billing.productsByID[plan.productID]?.displayPrice ?? fallback
    }

    private var ctaTitle: String {
        switch selectedPlan {
        case .annual:
            return billing.isAnnualTrialEligible
                ? "START 7-DAY FREE TRIAL"
                : "UNLOCK ANNUAL — \(displayPrice(for: .annual, fallback: "$39.99"))"
        case .lifetime:
            return "UNLOCK FOREVER — \(displayPrice(for: .lifetime, fallback: "$59.99"))"
        case .monthly:
            return "CONTINUE — \(displayPrice(for: .monthly, fallback: "$5.99")) / MO"
        }
    }

    private var ctaFootnote: String {
        switch selectedPlan {
        case .annual:
            let p = displayPrice(for: .annual, fallback: "$39.99")
            return billing.isAnnualTrialEligible
                ? "$0.00 due today · Then \(p)/year · Cancel anytime in Settings."
                : "Billed \(p) annually · Cancel anytime in Apple Account Settings."
        case .lifetime:
            return "One-time Founding Month purchase · Never billed again."
        case .monthly:
            return "Billed monthly · Cancel anytime in 2 taps."
        }
    }

    var body: some View {
        ZStack {
            palette.chassisBase.ignoresSafeArea()

            VStack(spacing: 0) {
                    // Top Bar: Honest, Immediately Visible Dismiss Button (Zero Dark Patterns)
                    HStack {
                        Text(context.eyebrow)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .kerning(1.8)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(palette.hardwareAccent))

                        Spacer()

                        Button(action: onDismiss) {
                            Text(context == .onboarding ? "Use 1 Free Alarm" : "Close")
                                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                .foregroundStyle(palette.primaryInk)
                                .padding(.horizontal, 12)
                                .frame(minHeight: 44)
                                .background(
                                    Capsule()
                                        .fill(palette.chassisPlate)
                                        .overlay(Capsule().strokeBorder(palette.chassisBorder, lineWidth: 1))
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("paywall_dismiss_button")
                    }

                    .padding(.horizontal, 20)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // Contextual Hardware Headline
                    VStack(alignment: .leading, spacing: 6) {
                        Text(context.headline)
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.primaryInk)
                        Text(context.subheadline)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(palette.secondaryInk)
                    }

                    // 4 Precision Spec Value Rows
                    VStack(alignment: .leading, spacing: 10) {
                        specRow("01", "All 3 Mechanical Disarm Rituals + 5-Min Wake Check")
                        specRow("02", "4 Braun & OP-1 Hardware Chassis + Matching App Icons")
                        specRow("03", "3-Fader Bedtime Wind-Down + All 6 Acoustic Chimes")
                        specRow("04", "Unlimited Alarm Slots + Private iCloud Telemetry Sync")
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(palette.chassisPlate)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(palette.chassisBorder, lineWidth: 1.2)
                            )
                    )

                    // 3 Transparent Pricing Cards
                    VStack(spacing: 10) {
                        planCard(
                            plan: .annual,
                            title: "ANNUAL PRO",
                            badge: "7 DAYS FREE · BEST VALUE",
                            price: "\(displayPrice(for: .annual, fallback: "$39.99"))/yr",
                            detail: billing.isAnnualTrialEligible ? "Full 7-day free trial" : "Annual subscription"
                        )
                        planCard(
                            plan: .lifetime,
                            title: "FOUNDING LIFETIME",
                            badge: "LAUNCH MONTH · PAY ONCE",
                            price: displayPrice(for: .lifetime, fallback: "$59.99"),
                            detail: "One-time purchase · Own forever, zero recurring bills"
                        )
                        planCard(
                            plan: .monthly,
                            title: "MONTHLY PRO",
                            badge: nil,
                            price: "\(displayPrice(for: .monthly, fallback: "$5.99"))/mo",
                            detail: "Flexible monthly access · Zero weekly traps"
                        )
                    }

                    if let statusBanner {
                        Text(statusBanner)
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.hardwareAccent)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }

                    // Primary Hardware Orange CTA Keycap
                    Button {
                        Task { await performPurchase() }
                    } label: {
                        HStack {
                            if isPurchasing {
                                ProgressView().tint(.white)
                            } else {
                                Text(ctaTitle)
                                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                                    .kerning(1.2)
                            }
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(palette.hardwareAccent)
                                .shadow(color: palette.hardwareAccent.opacity(0.35), radius: 10, x: 0, y: 6)
                        )
                    }
                    .disabled(isPurchasing)
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("paywall_cta_button")

                    Text(ctaFootnote)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.secondaryInk)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .multilineTextAlignment(.center)

                    // Guideline 3.1.2 Mandatory Footer Links
                    HStack(spacing: 18) {
                        Button("Restore Purchases") {
                            Task {
                                let ok = await billing.restorePurchases()
                                statusBanner = ok ? "PRO ACCESS RESTORED" : "NO ACTIVE PURCHASES FOUND"
                                if ok { onUnlocked() }
                            }
                        }
                        .accessibilityIdentifier("paywall_restore_button")

                        Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                        Link("Privacy Policy", destination: URL(string: "https://detentapp.com/privacy")!)
                    }
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.secondaryInk)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 4)

                    Text("Subscriptions renew automatically unless canceled at least 24 hours before the end of the current period in iOS Account Settings. Founding Lifetime is a single non-consumable purchase.")
                        .font(.system(size: 10))
                        .foregroundStyle(palette.secondaryInk.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
        }
        }
        .task {
            LocalFunnelLogger.log(.paywallViewed)
            if billing.productsByID.isEmpty {
                await billing.loadProducts()
            }
        }
    }

    private func specRow(_ index: String, _ copy: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(index)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.hardwareAccent)
            Text(copy)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(palette.primaryInk)
        }
    }

    private func planCard(
        plan: PaywallPlanChoice,
        title: String,
        badge: String?,
        price: String,
        detail: String
    ) -> some View {
        let isSelected = (selectedPlan == plan)
        return Button {
            selectedPlan = plan
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(isSelected ? palette.hardwareAccent : palette.cavityShadow.opacity(0.4))
                            .frame(width: 10, height: 10)
                        Text(title)
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .kerning(1.1)
                            .foregroundStyle(palette.primaryInk)
                    }
                    Spacer()
                    Text(price)
                        .font(.system(size: 17, weight: .bold, design: .monospaced).monospacedDigit())
                        .foregroundStyle(palette.primaryInk)
                }

                HStack {
                    Text(detail)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.secondaryInk)
                    Spacer()
                    if let badge {
                        Text(badge)
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(isSelected ? .white : palette.hardwareAccent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(
                                Capsule().fill(isSelected ? palette.hardwareAccent : palette.hardwareAccent.opacity(0.14))
                            )
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(palette.chassisPlate)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(
                                isSelected ? palette.hardwareAccent : palette.chassisBorder,
                                lineWidth: isSelected ? 2.2 : 1.0
                            )
                    )
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("paywall_plan_\(plan.rawValue)")
    }

    private func performPurchase() async {
        isPurchasing = true
        statusBanner = nil
        defer { isPurchasing = false }
        let outcome = await billing.purchase(productID: selectedPlan.productID)
        switch outcome {
        case .purchased:
            LocalFunnelLogger.log(.purchaseCompleted)
            TactileEngine.shared.play(try HapticEventLibrary.disarmSuccessFanfare())
            onUnlocked()
        case .cancelled:
            break
        case .pending:
            statusBanner = "PURCHASE PENDING APPROVAL"
        case .failed(let message):
            statusBanner = message
        }
    }
}
