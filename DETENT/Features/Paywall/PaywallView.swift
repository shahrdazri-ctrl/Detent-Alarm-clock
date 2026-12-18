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
            return "One-time purchase. No subscription."
        case .monthly:
            return "Billed monthly · Cancel in Apple Account Settings."
        }
    }

    var body: some View {
        ZStack {
            HardwareChassisBackground(palette: palette)

            VStack(spacing: 0) {
                    HStack {
                        Text(context.eyebrow)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .kerning(1.8)
                            .foregroundStyle(Color.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(palette.hardwareAccent))
                            .accessibilityIdentifier("paywall_header")

                        Spacer()

                        Button(action: onDismiss) {
                            Text(context == .onboarding ? "Use 1 Free Alarm" : "Close")
                                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                .foregroundStyle(palette.primaryInk)
                                .padding(.horizontal, 12)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                                .background(
                                    Capsule()
                                        .fill(palette.chassisPlate)
                                        .overlay(Capsule().strokeBorder(palette.chassisBorder, lineWidth: 1))
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityActivationPoint(UnitPoint.center)
                        .accessibilityIdentifier("paywall_dismiss_button")
                    }

                    .padding(.horizontal, 20)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // Contextual Hardware Headline
                    VStack(alignment: .leading, spacing: 6) {
                        Text(context.headline)
                            .font(.system(size: 28, weight: .heavy))
                            .foregroundStyle(palette.primaryInk)
                        Text(context.subheadline)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(palette.secondaryInk)
                    }

                    HStack(spacing: 12) {
                        MachinedDial(palette: palette, diameter: 92, radians: 0.6, graduations: 60)
                            .overlay(DialHub().frame(width: 40, height: 40))
                        VStack(alignment: .leading, spacing: 8) {
                            specRow("01", "Three disarm modes and Wake Check")
                            specRow("02", "Four finishes and matching icons")
                            specRow("03", "Six chimes and a sleep mixer")
                            specRow("04", "Unlimited alarms")
                        }
                    }
                    .padding(14)
                    .background(palette.lcdCavity, in: RoundedRectangle(cornerRadius: 20))

                    // 3 Transparent Pricing Cards
                    VStack(spacing: 10) {
                        planCard(
                            plan: .annual,
                            title: "ANNUAL PRO",
                            badge: billing.isAnnualTrialEligible ? "7 DAYS FREE" : nil,
                            price: "\(displayPrice(for: .annual, fallback: "$39.99"))/yr",
                            detail: "Annual subscription"
                        )
                        planCard(
                            plan: .lifetime,
                            title: "FOUNDING LIFETIME",
                            badge: "PAY ONCE",
                            price: displayPrice(for: .lifetime, fallback: "$59.99"),
                            detail: "Lifetime access"
                        )
                        planCard(
                            plan: .monthly,
                            title: "MONTHLY PRO",
                            badge: nil,
                            price: "\(displayPrice(for: .monthly, fallback: "$5.99"))/mo",
                            detail: "Monthly subscription"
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
                                ProgressView().tint(.black)
                            } else {
                                Text(ctaTitle)
                                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                                    .kerning(1.2)
                            }
                        }
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(KeySurface(palette: palette, selected: true))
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
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(palette.lcdPrimaryDigit)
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
                            .foregroundStyle(isSelected ? Color.black : palette.primaryInk)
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
