//
//  NotificationManager.swift
//  medicine box
//
//  Created by IF on 2026/3/2.
//

import Foundation
import UserNotifications

/// 本地通知管理器：负责药品到期提醒的注册与取消
final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    private let center = UNUserNotificationCenter.current()

    // MARK: - 权限请求

    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            print("通知权限请求失败: \(error)")
            return false
        }
    }

    // MARK: - 注册通知

    /// 为药品注册 3 个到期提醒（提前30天、提前7天、当天）
    /// 首次调用时自动请求通知权限
    func scheduleNotifications(for medicine: Medicine) async {
        // 首次保存时请求通知权限
        let granted = await requestAuthorization()
        guard granted else { return }

        // 先取消已有通知
        cancelNotifications(for: medicine.id)

        let reminders: [(days: Int, suffix: String, body: String)] = [
            (30, "30d", "您的【\(medicine.name)】将在 30 天后过期，请留意。"),
            (7,  "7d",  "您的【\(medicine.name)】还有 7 天过期，建议及时更换。"),
            (0,  "0d",  "您的【\(medicine.name)】已过期，请勿使用并妥善丢弃。")
        ]

        for reminder in reminders {
            guard let triggerDate = Calendar.current.date(byAdding: .day, value: -reminder.days, to: medicine.expiryDate) else { continue }

            // 跳过已过去的提醒时间
            if triggerDate <= .now { continue }

            let content = UNMutableNotificationContent()
            content.title = "药品到期提醒"
            content.body = reminder.body
            content.sound = .default

            let components = Calendar.current.dateComponents([.year, .month, .day, .hour], from: triggerDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

            let identifier = "\(medicine.id)-\(reminder.suffix)"
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

            do {
                try await center.add(request)
            } catch {
                print("注册通知失败 [\(identifier)]: \(error)")
            }
        }
    }

    // MARK: - 取消通知

    /// 取消某药品的所有已注册通知
    func cancelNotifications(for medicineId: String) {
        let identifiers = ["30d", "7d", "0d"].map { "\(medicineId)-\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}
