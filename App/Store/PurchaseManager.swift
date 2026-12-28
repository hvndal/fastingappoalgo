import StoreKit

/// StoreKit 2: one non-consumable. No prompts unless the user opens the unlock screen.
@MainActor
final class PurchaseManager: ObservableObject {
    static let productID = "lifetime_unlock"

    /// What the unlock screen says about the last thing the user asked for.
    enum Status: Equatable {
        case idle, purchasing, restoring
        /// Waiting for someone's approval. It unlocks by itself once given.
        case pending
        case failed(String)
        case restored, nothingToRestore
    }

    @Published private(set) var product: Product?
    @Published private(set) var isUnlocked = SharedStore.shared.isUnlocked
    @Published private(set) var status = Status.idle

    var isWorking: Bool { status == .purchasing || status == .restoring }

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
        guard !isWorking else { return }
        status = .purchasing
        if product == nil { await load() }
        guard let product else {
            status = .failed(String(localized: "The store is not available right now."))
            return
        }
        do {
            switch try await product.purchase() {
            case .success(let result):
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await refreshEntitlement()
                    status = .idle
                } else {
                    status = .failed(String(localized: "The purchase could not be verified."))
                }
            case .pending:
                status = .pending
            case .userCancelled:
                status = .idle
            @unknown default:
                status = .idle
            }
        } catch {
            status = .failed(error.localizedDescription)
        }
    }

    func restore() async {
        guard !isWorking else { return }
        status = .restoring
        do {
            try await AppStore.sync()
        } catch {
            status = .failed(error.localizedDescription)
            return
        }
        await refreshEntitlement()
        status = isUnlocked ? .restored : .nothingToRestore
    }

    /// Forgets a finished result, so the screen starts clean next time. A pending purchase stays.
    func clearResult() {
        if !isWorking && status != .pending { status = .idle }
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
