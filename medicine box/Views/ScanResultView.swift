//
//  ScanResultView.swift
//  medicine box
//
//  Created by IF on 2026/3/2.
//

import SwiftUI

/// OCR 识别结果选择视图
struct ScanResultView: View {
    let result: OCRManager.ScanResult
    let onNameSelected: (String) -> Void
    let onDateSelected: (Date) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                // 日期候选
                if !result.candidateDates.isEmpty {
                    Section("识别到的日期（点击选择有效期）") {
                        ForEach(result.candidateDates, id: \.self) { date in
                            Button {
                                onDateSelected(date)
                                dismiss()
                            } label: {
                                HStack {
                                    Image(systemName: "calendar")
                                        .foregroundStyle(.blue)
                                    Text(date, format: .dateTime.year().month().day())
                                }
                            }
                        }
                    }
                }

                // 药品名称候选
                if !result.candidateNames.isEmpty {
                    Section("识别到的文字（点击选择药品名称）") {
                        ForEach(result.candidateNames, id: \.self) { name in
                            Button {
                                onNameSelected(name)
                                dismiss()
                            } label: {
                                HStack {
                                    Image(systemName: "textformat")
                                        .foregroundStyle(.green)
                                    Text(name)
                                }
                            }
                        }
                    }
                }

                // 全部文本
                if !result.allTexts.isEmpty {
                    Section("全部识别文本") {
                        ForEach(result.allTexts, id: \.self) { text in
                            Text(text)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if result.candidateDates.isEmpty && result.candidateNames.isEmpty {
                    ContentUnavailableView(
                        "未识别到有效信息",
                        systemImage: "doc.text.magnifyingglass",
                        description: Text("请尝试拍摄更清晰的图片")
                    )
                }
            }
            .navigationTitle("识别结果")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
