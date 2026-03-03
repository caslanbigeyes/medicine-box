//
//  ContentView.swift
//  medicine box
//
//  Created by IF on 2026/3/2.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Medicine.expiryDate) private var medicines: [Medicine]

    @State private var searchText = ""
    @State private var showingAddView = false
    @State private var editingMedicine: Medicine?

    // MARK: - 过滤后的药品列表

    private var filteredMedicines: [Medicine] {
        if searchText.isEmpty { return medicines }
        return medicines.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.tags.contains(where: { $0.localizedCaseInsensitiveContains(searchText) })
        }
    }

    // MARK: - 统计数据

    private var healthyCount: Int { medicines.filter { $0.status == .healthy }.count }
    private var expiringSoonCount: Int { medicines.filter { $0.status == .expiringSoon }.count }
    private var expiredCount: Int { medicines.filter { $0.status == .expired }.count }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 0) {
                    dashboardView
                    SceneGuideView()
                        .padding(.bottom, 8)
                    listView
                }

                // FAB 悬浮添加按钮
                addButton
            }
            .navigationTitle("药箱管家")
            .searchable(text: $searchText, prompt: "搜索药品名称或标签")
            .sheet(isPresented: $showingAddView) {
                AddMedicineView()
            }
            .sheet(item: $editingMedicine) { medicine in
                AddMedicineView(editingMedicine: medicine)
            }
        }
    }

    // MARK: - 状态看板

    private var dashboardView: some View {
        HStack(spacing: 16) {
            StatCard(title: "全部", count: medicines.count, color: .primary)
            StatCard(title: "安全", count: healthyCount, color: .green)
            StatCard(title: "临期", count: expiringSoonCount, color: .orange)
            StatCard(title: "过期", count: expiredCount, color: .red)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }

    // MARK: - 药品列表

    private var listView: some View {
        Group {
            if filteredMedicines.isEmpty {
                ContentUnavailableView(
                    searchText.isEmpty ? "暂无药品" : "未找到匹配药品",
                    systemImage: searchText.isEmpty ? "cross.case" : "magnifyingglass",
                    description: Text(searchText.isEmpty ? "点击右下角按钮添加药品" : "尝试其他搜索词")
                )
            } else {
                List {
                    ForEach(filteredMedicines, id: \.id) { medicine in
                        MedicineRowView(medicine: medicine)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    deleteMedicine(medicine)
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                                Button {
                                    editingMedicine = medicine
                                } label: {
                                    Label("编辑", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                    }
                }
                .listStyle(.plain)
            }
        }
    }

    // MARK: - FAB 按钮

    private var addButton: some View {
        Button {
            showingAddView = true
        } label: {
            Image(systemName: "plus")
                .font(.title2.bold())
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(Circle().fill(.blue))
                .shadow(color: .blue.opacity(0.3), radius: 8, y: 4)
        }
        .padding(.trailing, 20)
        .padding(.bottom, 20)
    }

    // MARK: - 删除

    private func deleteMedicine(_ medicine: Medicine) {
        NotificationManager.shared.cancelNotifications(for: medicine.id)
        modelContext.delete(medicine)
    }
}

// MARK: - 统计卡片组件

private struct StatCard: View {
    let title: String
    let count: Int
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(.title2.bold())
                .foregroundStyle(color)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(color.opacity(0.1))
        )
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Medicine.self, inMemory: true)
        .environment(StoreManager())
}
