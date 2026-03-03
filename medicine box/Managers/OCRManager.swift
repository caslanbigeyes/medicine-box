//
//  OCRManager.swift
//  medicine box
//
//  Created by IF on 2026/3/2.
//

import UIKit
import Vision

/// OCR 识别管理器：从图片中提取药品名称和有效期
final class OCRManager {

    /// OCR 识别结果
    struct ScanResult {
        var allTexts: [String]       // 所有识别到的文本行
        var candidateDates: [Date]   // 匹配到的日期候选
        var candidateNames: [String] // 药品名称候选
    }

    // MARK: - 日期格式匹配模式

    private static let datePatterns: [(regex: String, format: String)] = [
        (#"\d{4}-\d{2}-\d{2}"#,       "yyyy-MM-dd"),
        (#"\d{4}\.\d{2}\.\d{2}"#,     "yyyy.MM.dd"),
        (#"\d{4}/\d{2}/\d{2}"#,       "yyyy/MM/dd"),
        (#"\d{4}年\d{1,2}月\d{1,2}日"#, "yyyy年M月d日"),
        (#"\d{4}年\d{1,2}月"#,         "yyyy年M月"),
        (#"\d{6}"#,                    "yyyyMM"),    // 202512 格式
        (#"\d{8}"#,                    "yyyyMMdd"),   // 20251231 格式
    ]

    /// 日期关键词，用于在上下文中定位有效期
    private static let dateKeywords = ["有效期", "效期", "失效", "到期", "有效日期", "EXP", "Exp", "exp", "EXPIRY", "VALID"]

    /// 药品名称排除词（不太可能是药名的内容）
    private static let nameExclusions = ["生产日期", "有效期", "批准文号", "批号", "规格", "产地",
                                         "生产企业", "注意事项", "用法用量", "成份", "性状"]

    // MARK: - 执行 OCR

    /// 从 UIImage 执行文字识别
    static func recognize(image: UIImage) async -> ScanResult {
        guard let cgImage = image.cgImage else {
            return ScanResult(allTexts: [], candidateDates: [], candidateNames: [])
        }

        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: ScanResult(allTexts: [], candidateDates: [], candidateNames: []))
                    return
                }

                let texts = observations.compactMap { $0.topCandidates(1).first?.string }
                let dates = extractDates(from: texts)
                let names = extractNames(from: texts)

                continuation.resume(returning: ScanResult(
                    allTexts: texts,
                    candidateDates: dates,
                    candidateNames: names
                ))
            }

            request.recognitionLanguages = ["zh-Hans", "en"]
            request.recognitionLevel = .accurate

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                print("OCR 识别失败: \(error)")
                continuation.resume(returning: ScanResult(allTexts: [], candidateDates: [], candidateNames: []))
            }
        }
    }

    // MARK: - 日期提取

    private static func extractDates(from texts: [String]) -> [Date] {
        var results: [Date] = []
        let joined = texts.joined(separator: " ")

        for (pattern, format) in datePatterns {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            let matches = regex.matches(in: joined, range: NSRange(joined.startIndex..., in: joined))

            for match in matches {
                guard let range = Range(match.range, in: joined) else { continue }
                let dateString = String(joined[range])

                let formatter = DateFormatter()
                formatter.dateFormat = format
                formatter.locale = Locale(identifier: "zh_CN")

                if let date = formatter.date(from: dateString) {
                    // 仅保留合理范围内的日期（2020-2040）
                    let year = Calendar.current.component(.year, from: date)
                    if (2020...2040).contains(year) {
                        results.append(date)
                    }
                }
            }
        }

        // 去重并按日期排序
        let unique = Array(Set(results.map { Calendar.current.startOfDay(for: $0) })).sorted()
        return unique
    }

    // MARK: - 药品名称提取

    private static func extractNames(from texts: [String]) -> [String] {
        texts.filter { text in
            // 长度合理（2-20字符）
            guard text.count >= 2 && text.count <= 20 else { return false }
            // 排除纯数字
            guard text.rangeOfCharacter(from: .letters) != nil else { return false }
            // 排除日期关键词行
            guard !dateKeywords.contains(where: { text.contains($0) }) else { return false }
            // 排除非药名行
            guard !nameExclusions.contains(where: { text.contains($0) }) else { return false }
            return true
        }
    }
}
