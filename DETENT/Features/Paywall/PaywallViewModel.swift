public enum PaywallPlanChoice: String, CaseIterable, Sendable, Identifiable {
    case annual
    case lifetime
    case monthly
    public var id: String { rawValue }

    public var productID: String {
        switch self {
        case .annual: return AppConstants.ProductID.annual
        case .lifetime: return AppConstants.ProductID.lifetime
        case .monthly: return AppConstants.ProductID.monthly
        }
    }
}
