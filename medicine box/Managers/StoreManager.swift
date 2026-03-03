//
//  StoreManager.swift
//  medicine box
//
//  Created by IF on 2026/3/2.
//

import Foundation
import StoreKit

/// StoreKit 2 内购管理器
/// 管理 Pro 权限状态、商品拉取、购买与恢复
@Observable
final class StoreManager {

    // MARK: - 商品 ID

    /// App Store Connect 中配置的商品标识符
    static let yearlyProductID = "com.lilingfeng.medicinebox.pro.yearly"
    static let lifetimeProductID = "com.lilingfeng.medicinebox.pro.lifetime"

    /// 免费版药品数量上限
    static let freeLimit = 15

    // MARK: - 公开状态

    /// 是否为 Pro 用户
    var isPro = false

    /// 可购买商品列表
    var products: [Product] = []

    /// 购买进行中
    var isPurchasing = false

    /// 错误信息
    var errorMessage: String?

    // MARK: - 私有

    private var transactionListener: Task<Void, Never>?

    init() {
        // 启动时监听交易更新
        transactionListener = listenForTransactions()
        // 启动时校验权限
        Task {
            await checkEntitlements()
            await loadProducts()
        }
    }

    deinit {
        transactionListener?.cancel()
    }

    // MARK: - 加载商品

    func loadProducts() async {
        do {
            let storeProducts = try await Product.products(for: [
                Self.yearlyProductID,
                Self.lifetimeProductID
            ])
            // 按价格排序（年费在前）
            products = storeProducts.sorted { $0.price < $1.price }
        } catch {
            print("商品加载失败: \(error)")
        }
    }

    // MARK: - 购买

    func purchase(_ product: Product) async {
        isPurchasing = true
        errorMessage = nil

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try Self.checkVerified(verification)
                await transaction.finish()
                await checkEntitlements()
            case .userCancelled:
                break
            case .pending:
                errorMessage = "购买等待审批中"
            @unknown default:
                break
            }
        } catch {
            errorMessage = "购买失败：\(error.localizedDescription)"
        }

        isPurchasing = false
    }

    // MARK: - 恢复购买

    func restore() async {
        isPurchasing = true
        errorMessage = nil

        do {
            try await AppStore.sync()
            await checkEntitlements()
        } catch {
            errorMessage = "恢复购买失败：\(error.localizedDescription)"
        }

        isPurchasing = false
    }

    // MARK: - 权限校验

    /// 使用 Transaction.currentEntitlements 静默校验用户权限
    func checkEntitlements() async {
        var hasPro = false

        for await result in Transaction.currentEntitlements {
            if let transaction = try? Self.checkVerified(result) {
                if transaction.productID == Self.yearlyProductID ||
                   transaction.productID == Self.lifetimeProductID {
                    hasPro = true
                }
            }
        }

        isPro = hasPro
    }

    // MARK: - 交易监听

    /// 监听交易更新（续订、退款等）
    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if let transaction = try? Self.checkVerified(result) {
                    await transaction.finish()
                    await self?.checkEntitlements()
                }
            }
        }
    }

    // MARK: - 验证

    private nonisolated static func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreError.verificationFailed
        case .verified(let item):
            return item
        }
    }
}

// MARK: - 错误类型

enum StoreError: LocalizedError {
    case verificationFailed

    var errorDescription: String? {
        switch self {
        case .verificationFailed:
            "交易验证失败"
        }
    }
}
