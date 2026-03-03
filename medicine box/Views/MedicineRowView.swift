//
//  MedicineRowView.swift
//  medicine box
//
//  Created by IF on 2026/3/2.
//

import SwiftUI

struct MedicineRowView: View {
    let medicine: Medicine

    private var statusColor: Color {
        switch medicine.status {
        case .healthy: .green
        case .expiringSoon: .orange
        case .expired: .red
        }
    }

    private var daysText: String {
        let days = medicine.daysUntilExpiry
        if days < 0 {
            return "已过期\(-days)天"
        } else if days == 0 {
            return "今天到期"
        } else {
            return "剩余\(days)天"
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            // 状态指示条
            RoundedRectangle(cornerRadius: 2)
                .fill(statusColor)
                .frame(width: 4, height: 44)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(medicine.name)
                        .font(.body.bold())

                    if !medicine.amount.isEmpty {
                        Text(medicine.amount)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 6) {
                    ForEach(medicine.tags, id: \.self) { tag in
                        Text(tag)
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Capsule().fill(.blue.opacity(0.1))
                            )
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(daysText)
                    .font(.subheadline.bold())
                    .foregroundStyle(statusColor)

                Text(medicine.expiryDate, format: .dateTime.year().month().day())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
