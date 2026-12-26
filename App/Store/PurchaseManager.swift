import StoreKit

/// StoreKit 2: one non-consumable. No prompts unless the user opens the unlock screen.
@MainActor
final class PurchaseManager: ObservableObject {
    static let productID = "lifetime_unlock"

    @Published private(set) var product: Product?
    @Published private(set) var isUnlocked = SharedStore.shared.isUnlocked
    @Published private(set) var isWorking = false
    @Published var message: String?

    private var updates: Task<Void, Never>?

    init() {
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self?.refreshEntitlement()
                }
            }
        }
    }

    deinit { updates?.cancel() }

    func load() async {
        product = try? await Product.products(for: [Self.productID]).first
        await refreshEntitlement()
    }

    func purchase() async {
        if product == nil { await load() }
        guard let product else {
            message = String(localized: "The store is not available right now.")
            return
        }
        isWorking = true
        defer { isWorking = false }
        do {
            switch try await product.purchase() {
            case .success(let result):
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await refreshEntitlement()
                } else {
                    message = String(localized: "The purchase could not be verified.")
                }
            case .pending:
                message = String(localized: "Waiting for approval.")
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = error.localizedDescription
        }
    }

    func restore() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await AppStore.sync()
        } catch {
            message = error.localizedDescription
            return
        }
        await refreshEntitlement()
        if !isUnlocked { message = String(localized: "No previous purchase found.") }
    }

    func refreshEntitlement() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productID, transaction.revocationDate == nil {
                owned = true
            }
        }
        let changed = owned != SharedStore.shared.isUnlocked
        isUnlocked = owned
        SharedStore.shared.isUnlocked = owned
        if changed { await FastController.refresh() }
    }
}
