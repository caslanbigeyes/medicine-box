//
//  PaywallView.swift
//  medicine box
//
//  Created by IF on 2026/3/2.
//

import SwiftUI
import StoreKit

/// 付费墙视图
struct PaywallView: View {
    @Environment(StoreManager.self) private var storeManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    featuresSection
                    productsSection
                    restoreSection
                }
                .padding()
            }
            .navigationTitle("升级 Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    // MARK: - 头部

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "crown.fill")
                .font(.system(size: 48))
                .foregroundStyle(.orange)

            Text("解锁药箱管家 Pro")
                .font(.title2.bold())

            Text("不限药品数量 · 全部场景指南 · iCloud 同步")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 20)
    }

    // MARK: - 功能对比

    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            FeatureRow(icon: "infinity", text: "药品录入无上限", description: "免费版限 \(StoreManager.freeLimit) 款")
            FeatureRow(icon: "sparkles", text: "全部场景用药指南", description: "解锁所有高级场景")
            FeatureRow(icon: "icloud", text: "iCloud 家庭同步", description: "多设备数据自动同步")
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.blue.opacity(0.05))
        )
    }

    // MARK: - 商品列表

    private var productsSection: some View {
        VStack(spacing: 12) {
            if storeManager.products.isEmpty {
                // 商品未加载（未配置 App Store Connect 时的兜底显示）
                ProductPlaceholder(title: "年度订阅", price: "¥12.99/年", highlight: true)
                ProductPlaceholder(title: "终身买断", price: "¥29.99 一次性", highlight: false)
            } else {
                ForEach(storeManager.products, id: \.id) { product in
                    ProductCard(product: product, isPurchasing: storeManager.isPurchasing) {
                        Task { await storeManager.purchase(product) }
                    }
                }
            }

            if let error = storeManager.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }

    // MARK: - 恢复购买

    private var restoreSection: some View {
        Button {
            Task { await storeManager.restore() }
        } label: {
            Text("恢复购买")
                .font(.subheadline)
                .foregroundStyle(.blue)
        }
        .disabled(storeManager.isPurchasing)
        .padding(.bottom, 20)
    }
}

// MARK: - 功能行

private struct FeatureRow: View {
    let icon: String
    let text: String
    let description: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(.blue)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(text)
                    .font(.subheadline.bold())
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }
}

// MARK: - 商品卡片

private struct ProductCard: View {
    let product: Product
    let isPurchasing: Bool
    let action: () -> Void

    private var isYearly: Bool {
        product.id == StoreManager.yearlyProductID
    }

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isYearly ? "年度订阅" : "终身买断")
                        .font(.headline)
                    Text(isYearly ? "自动续费，可随时取消" : "一次购买，永久使用")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if isPurchasing {
                    ProgressView()
                } else {
                    Text(product.displayPrice)
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(.blue))
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isYearly ? .blue : .gray.opacity(0.3), lineWidth: isYearly ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isPurchasing)
    }
}

// MARK: - 商品占位（未配置 App Store Connect 时使用）

private struct ProductPlaceholder: View {
    let title: String
    let price: String
    let highlight: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text("App Store Connect 配置后生效")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(price)
                .font(.headline.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Capsule().fill(.gray))
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .stroke(highlight ? .blue : .gray.opacity(0.3), lineWidth: highlight ? 2 : 1)
        )
    }
}
