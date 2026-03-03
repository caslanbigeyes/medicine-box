//
//  Medicine.swift
//  medicine box
//
//  Created by IF on 2026/3/2.
//

import Foundation
import SwiftData

@Model
final class Medicine {
    var id: String
    var name: String
    var expiryDate: Date
    var tags: [String]
    var amount: String
    var createdAt: Date

    init(
        name: String,
        expiryDate: Date,
        tags: [String] = [],
        amount: String = "",
        createdAt: Date = .now
    ) {
        self.id = UUID().uuidString
        self.name = name
        self.expiryDate = expiryDate
        self.tags = tags
        self.amount = amount
        self.createdAt = createdAt
    }

    // MARK: - 状态计算

    /// 距过期天数（负数表示已过期）
    var daysUntilExpiry: Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: .now), to: Calendar.current.startOfDay(for: expiryDate)).day ?? 0
    }

    /// 药品过期状态
    var status: ExpiryStatus {
        let days = daysUntilExpiry
        if days < 0 { return .expired }
        if days <= 30 { return .expiringSoon }
        return .healthy
    }
}

// MARK: - 过期状态枚举

enum ExpiryStatus {
    case healthy      // 安全（>30天）
    case expiringSoon // 临期（<=30天）
    case expired      // 已过期

    var label: String {
        switch self {
        case .healthy: "安全"
        case .expiringSoon: "临期"
        case .expired: "已过期"
        }
    }

    var color: String {
        switch self {
        case .healthy: "green"
        case .expiringSoon: "orange"
        case .expired: "red"
        }
    }
}
