//
//  AIServiceManager.swift
//  my  app
//
//  AI 服务统一管理器 — 硅基流动优先，失败自动 fallback 到 Gemini
//

import Foundation
import Combine

@MainActor
class AIServiceManager: ObservableObject {
    static let shared = AIServiceManager()
    
    @Published var currentProvider: AIProviderType = .siliconFlow
    @Published var lastUsedProvider: AIProviderType?
    
    /// fallback 顺序：硅基流动 -> Gemini
    private let fallbackOrder: [AIProviderType] = [.siliconFlow, .gemini]
    
    private let providers: [AIProviderType: AIProvider] = [
        .gemini: GeminiProvider(),
        .siliconFlow: SiliconFlowProvider()
    ]
    
    /// 切换 AI 提供者
    func switchProvider(to provider: AIProviderType) {
        currentProvider = provider
    }
    
    /// 发送消息（非流式），自动 fallback
    func send(messages: [ChatMessage], model: String? = nil) async throws -> String {
        var lastError: Error?
        
        for providerType in fallbackOrder {
            guard let provider = providers[providerType] else { continue }
            do {
                let result = try await provider.sendMessage(messages: messages, model: model)
                lastUsedProvider = providerType
                return result
            } catch {
                lastError = error
                print("[\(providerType.rawValue)] 调用失败: \(error.localizedDescription)，尝试下一个...")
            }
        }
        
        throw lastError ?? AIServiceError.emptyResponse
    }
    
    /// 发送消息（流式），自动 fallback
    func stream(messages: [ChatMessage], model: String? = nil) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task { @MainActor in
                for providerType in self.fallbackOrder {
                    guard let provider = self.providers[providerType] else { continue }
                    do {
                        var received = false
                        for try await chunk in provider.streamMessage(messages: messages, model: model) {
                            received = true
                            continuation.yield(chunk)
                        }
                        if received {
                            self.lastUsedProvider = providerType
                            continuation.finish()
                            return
                        }
                    } catch {
                        print("[\(providerType.rawValue)] 流式调用失败: \(error.localizedDescription)，尝试下一个...")
                    }
                }
                continuation.finish(throwing: AIServiceError.emptyResponse)
            }
        }
    }

    /// 快捷方法：发送单条用户消息
    func ask(_ question: String, systemPrompt: String? = nil, model: String? = nil) async throws -> String {
        var messages: [ChatMessage] = []
        if let system = systemPrompt {
            messages.append(ChatMessage(role: .system, content: system))
        }
        messages.append(ChatMessage(role: .user, content: question))
        return try await send(messages: messages, model: model)
    }
}
