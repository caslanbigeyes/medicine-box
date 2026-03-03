//
//  SceneGuideView.swift
//  medicine box
//
//  Created by IF on 2026/3/2.
//

import SwiftUI
import SwiftData

struct SceneGuideView: View {
    @Environment(StoreManager.self) private var storeManager
    @Query(sort: \Medicine.expiryDate) private var medicines: [Medicine]
    @State private var selectedScene: SceneGuide?
    @State private var showingPaywall = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("场景用药指南")
                .font(.headline)
                .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(SceneGuide.presets, id: \.name) { scene in
                        SceneCard(scene: scene, matchCount: matchingMedicines(for: scene).count, isPro: storeManager.isPro) {
                            if scene.isPremium && !storeManager.isPro {
                                showingPaywall = true
                            } else {
                                selectedScene = scene
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .sheet(item: $selectedScene) { scene in
            SceneDetailSheet(scene: scene, medicines: matchingMedicines(for: scene))
        }
        .sheet(isPresented: $showingPaywall) {
            PaywallView()
        }
    }

    /// PRD 要求：匹配标签且 expiryDate > Now（仅显示未过期药品）
    private func matchingMedicines(for scene: SceneGuide) -> [Medicine] {
        medicines.filter { medicine in
            medicine.expiryDate > .now &&
            medicine.tags.contains(where: { scene.matchingTags.contains($0) })
        }
    }
}

// MARK: - SceneGuide Identifiable 扩展

extension SceneGuide: Identifiable {
    var id: String { name }
}

// MARK: - 场景卡片

private struct SceneCard: View {
    let scene: SceneGuide
    let matchCount: Int
    let isPro: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: scene.icon)
                        .font(.title2)
                        .foregroundStyle(scene.isPremium && !isPro ? .gray : .blue)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(scene.isPremium && !isPro ? .gray.opacity(0.1) : .blue.opacity(0.1)))

                    if scene.isPremium && !isPro {
                        Image(systemName: "lock.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                            .offset(x: 4, y: -4)
                    }
                }

                Text(scene.name)
                    .font(.caption.bold())
                    .foregroundStyle(.primary)

                if matchCount > 0 {
                    Text("\(matchCount)种")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 80)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(.background)
                    .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 场景详情 Bottom Sheet

private struct SceneDetailSheet: View {
    let scene: SceneGuide
    let medicines: [Medicine]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if medicines.isEmpty {
                    ContentUnavailableView(
                        "暂无相关药品",
                        systemImage: "cross.case",
                        description: Text("添加带有「\(scene.matchingTags.joined(separator: "、"))」标签的药品后将在此显示")
                    )
                } else {
                    VStack(alignment: .leading) {
                        Text("您的药箱中有以下药品适用于该场景：")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)
                            .padding(.top, 8)

                        List(medicines, id: \.id) { medicine in
                            MedicineRowView(medicine: medicine)
                        }
                        .listStyle(.plain)
                    }
                }
            }
            .navigationTitle(scene.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
