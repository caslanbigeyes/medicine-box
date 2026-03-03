//
//  AddMedicineView.swift
//  medicine box
//
//  Created by IF on 2026/3/2.
//

import SwiftUI
import SwiftData

struct AddMedicineView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(StoreManager.self) private var storeManager
    @Query private var allMedicines: [Medicine]

    /// 编辑模式时传入已有药品
    var editingMedicine: Medicine?

    @State private var name = ""
    @State private var expiryDate = Calendar.current.date(byAdding: .year, value: 1, to: .now) ?? .now
    @State private var selectedTags: Set<String> = []
    @State private var amount = ""

    // OCR 相关状态
    @State private var showingImageSource = false
    @State private var showingCamera = false
    @State private var showingPhotoLibrary = false
    @State private var showingScanResult = false
    @State private var scanResult: OCRManager.ScanResult?
    @State private var isScanning = false

    // 付费墙
    @State private var showingPaywall = false

    private var isEditing: Bool { editingMedicine != nil }

    // MARK: - 预设标签

    private let availableTags = ["感冒", "退烧", "止痛", "止咳", "消炎", "外用", "肠胃", "过敏", "维生素", "处方药", "儿童用药"]

    var body: some View {
        NavigationStack {
            Form {
                // 药品名称
                Section("药品名称") {
                    TextField("请输入药品名称", text: $name)
                }

                // 有效期
                Section("有效期至") {
                    DatePicker("过期日期", selection: $expiryDate, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                }

                // 标签
                Section("标签（可多选）") {
                    TagSelectionView(available: availableTags, selected: $selectedTags)
                }

                // 剩余药量
                Section("剩余药量（选填）") {
                    TextField("如：1盒、20片、半瓶", text: $amount)
                }

                // OCR 拍照识别
                Section("智能识别") {
                    Button {
                        showingImageSource = true
                    } label: {
                        HStack {
                            Image(systemName: "camera.viewfinder")
                            Text("拍照/相册识别药品信息")
                        }
                    }
                    .disabled(isScanning)

                    if isScanning {
                        HStack {
                            ProgressView()
                            Text("正在识别...")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "编辑药品" : "添加药品")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        save()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: loadEditingData)
            .confirmationDialog("选择图片来源", isPresented: $showingImageSource) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button("拍照") { showingCamera = true }
                }
                Button("从相册选择") { showingPhotoLibrary = true }
                Button("取消", role: .cancel) {}
            }
            .sheet(isPresented: $showingCamera) {
                ImagePickerView(sourceType: .camera) { image in
                    processImage(image)
                }
            }
            .sheet(isPresented: $showingPhotoLibrary) {
                ImagePickerView(sourceType: .photoLibrary) { image in
                    processImage(image)
                }
            }
            .sheet(isPresented: $showingScanResult) {
                if let result = scanResult {
                    ScanResultView(
                        result: result,
                        onNameSelected: { name = $0 },
                        onDateSelected: { expiryDate = $0 }
                    )
                }
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallView()
            }
        }
    }

    // MARK: - 加载编辑数据

    private func loadEditingData() {
        guard let medicine = editingMedicine else { return }
        name = medicine.name
        expiryDate = medicine.expiryDate
        selectedTags = Set(medicine.tags)
        amount = medicine.amount
    }

    // MARK: - OCR 处理

    private func processImage(_ image: UIImage) {
        isScanning = true
        Task {
            let result = await OCRManager.recognize(image: image)
            scanResult = result
            isScanning = false
            showingScanResult = true
        }
    }

    // MARK: - 保存

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else { return }

        // PRD: 免费版限制 15 款药品，保存第 16 款时弹出付费墙
        if !isEditing && !storeManager.isPro && allMedicines.count >= StoreManager.freeLimit {
            showingPaywall = true
            return
        }

        if let medicine = editingMedicine {
            // 编辑模式
            medicine.name = trimmedName
            medicine.expiryDate = expiryDate
            medicine.tags = Array(selectedTags)
            medicine.amount = amount.trimmingCharacters(in: .whitespaces)

            Task {
                await NotificationManager.shared.scheduleNotifications(for: medicine)
            }
        } else {
            // 新增模式
            let medicine = Medicine(
                name: trimmedName,
                expiryDate: expiryDate,
                tags: Array(selectedTags),
                amount: amount.trimmingCharacters(in: .whitespaces)
            )
            modelContext.insert(medicine)

            Task {
                await NotificationManager.shared.scheduleNotifications(for: medicine)
            }
        }

        dismiss()
    }
}

// MARK: - 标签选择组件

private struct TagSelectionView: View {
    let available: [String]
    @Binding var selected: Set<String>

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(available, id: \.self) { tag in
                TagChip(text: tag, isSelected: selected.contains(tag)) {
                    if selected.contains(tag) {
                        selected.remove(tag)
                    } else {
                        selected.insert(tag)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 单个标签 Chip

private struct TagChip: View {
    let text: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule().fill(isSelected ? .blue : .gray.opacity(0.15))
                )
                .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 流式布局

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = layout(in: proposal.width ?? 0, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(in: bounds.width, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
                proposal: .unspecified
            )
        }
    }

    private func layout(in width: CGFloat, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxWidth = max(maxWidth, x)
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), positions)
    }
}
