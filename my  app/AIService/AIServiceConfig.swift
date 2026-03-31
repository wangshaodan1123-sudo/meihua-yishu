//
//  AIServiceConfig.swift
//  my  app
//
//  API 配置管理，API Key 稍后填入
//

import Foundation

struct AIServiceConfig {
    // MARK: - Gemini 配置
    static var geminiAPIKey: String = "AIzaSyCaPuuG7rXYtMN0BiZHCNMZgVG5pze3BOI"
    static var geminiBaseURL: String = "https://generativelanguage.googleapis.com/v1beta"
    static var geminiDefaultModel: String = "gemini-2.0-flash"
    
    // MARK: - 硅基流动配置
    static var siliconFlowAPIKey: String = "sk-hxqptnbcontxzohzjwefklshfuyqgfeynhkitubdpnquwfwd"
    static var siliconFlowBaseURL: String = "https://api.siliconflow.cn/v1"
    static var siliconFlowDefaultModel: String = "Qwen/Qwen2.5-7B-Instruct"
}
