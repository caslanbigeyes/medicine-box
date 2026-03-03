//
//  SceneGuide.swift
//  medicine box
//
//  Created by IF on 2026/3/2.
//

import Foundation

/// 用药场景预设数据
struct SceneGuide {
    let name: String
    let icon: String
    let matchingTags: [String]  // 匹配标签
    let description: String
    let isPremium: Bool         // 是否为高级场景（Pro 解锁）

    /// 预设场景列表（PRD 定义的 4 个核心场景 + 扩展场景）
    static let presets: [SceneGuide] = [
        // PRD 核心场景
        SceneGuide(name: "发热感冒", icon: "thermometer.medium", matchingTags: ["感冒", "退烧", "止咳"], description: "发烧、感冒、咳嗽常用药", isPremium: false),
        SceneGuide(name: "差旅备药", icon: "suitcase", matchingTags: ["感冒", "肠胃", "止痛", "外用"], description: "出差旅行必备药品", isPremium: false),
        SceneGuide(name: "儿童常见", icon: "figure.and.child.holdinghands", matchingTags: ["儿童用药", "退烧"], description: "儿童常见病症用药", isPremium: false),
        SceneGuide(name: "外伤应急", icon: "bandage", matchingTags: ["外用", "消炎"], description: "擦伤、割伤、烫伤应急处理", isPremium: false),
        // 扩展场景（高级）
        SceneGuide(name: "肠胃不适", icon: "stomach", matchingTags: ["肠胃"], description: "腹泻、胃痛、消化不良", isPremium: true),
        SceneGuide(name: "过敏反应", icon: "allergens", matchingTags: ["过敏"], description: "皮肤过敏、鼻炎", isPremium: true),
        SceneGuide(name: "日常保健", icon: "leaf", matchingTags: ["维生素"], description: "维生素、保健品", isPremium: true),
    ]
}
