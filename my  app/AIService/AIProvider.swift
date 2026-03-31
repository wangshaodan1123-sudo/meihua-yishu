//
//  AIProvider.swift
//  my  app
//
//  AI 服务提供者协议和枚举定义
//

import Foundation

/// AI 服务提供者类型
enum AIProviderType: String, CaseIterable, Identifiable {
    case gemini = "Gemini"
    case siliconFlow = "硅基流动"
    
    var id: String { rawValue }
}

/// 聊天消息角色
enum MessageRole: String, Codable {
    case system
    case user
    case assistant
}

/// 聊天消息
struct ChatMessage: Identifiable, Codable {
    let id: UUID
    let role: MessageRole
    let content: String
    
    init(role: MessageRole, content: String) {
        self.id = UUID()
        self.role = role
        self.content = content
    }
}

/// AI 服务协议 — 所有 Provider 统一实现
protocol AIProvider {
    var providerType: AIProviderType { get }
    
    /// 发送消息并获取回复
    func sendMessage(messages: [ChatMessage], model: String?) async throws -> String
    
    /// 流式发送消息
    func streamMessage(messages: [ChatMessage], model: String?) -> AsyncThrowingStream<String, Error>
}
