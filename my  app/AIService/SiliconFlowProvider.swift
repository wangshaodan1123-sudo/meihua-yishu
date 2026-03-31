//
//  SiliconFlowProvider.swift
//  my  app
//
//  硅基流动 API 调用实现（兼容 OpenAI 格式）
//

import Foundation

class SiliconFlowProvider: AIProvider {
    let providerType: AIProviderType = .siliconFlow
    
    private var apiKey: String { AIServiceConfig.siliconFlowAPIKey }
    private var baseURL: String { AIServiceConfig.siliconFlowBaseURL }
    
    // MARK: - OpenAI 兼容请求/响应模型
    
    private struct ChatRequest: Encodable {
        let model: String
        let messages: [RequestMessage]
        let stream: Bool
    }
    
    private struct RequestMessage: Encodable {
        let role: String
        let content: String
    }
    
    private struct ChatResponse: Decodable {
        let choices: [Choice]
    }
    
    private struct Choice: Decodable {
        let message: ResponseMessage?
        let delta: ResponseMessage?
    }
    
    private struct ResponseMessage: Decodable {
        let content: String?
    }
    
    // MARK: - 发送消息
    
    func sendMessage(messages: [ChatMessage], model: String?) async throws -> String {
        guard !apiKey.isEmpty else { throw AIServiceError.invalidAPIKey }
        
        let urlString = "\(baseURL)/chat/completions"
        guard let url = URL(string: urlString) else { throw AIServiceError.invalidURL }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let requestMessages = messages.map { RequestMessage(role: $0.role.rawValue, content: $0.content) }
        let body = ChatRequest(
            model: model ?? AIServiceConfig.siliconFlowDefaultModel,
            messages: requestMessages,
            stream: false
        )
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIServiceError.networkError(URLError(.badServerResponse))
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorMsg = String(data: data, encoding: .utf8) ?? "未知错误"
            throw AIServiceError.serverError(statusCode: httpResponse.statusCode, message: errorMsg)
        }
        
        let chatResponse = try JSONDecoder().decode(ChatResponse.self, from: data)
        
        guard let text = chatResponse.choices.first?.message?.content else {
            throw AIServiceError.emptyResponse
        }
        
        return text
    }
    
    // MARK: - 流式消息
    
    func streamMessage(messages: [ChatMessage], model: String?) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard !apiKey.isEmpty else { throw AIServiceError.invalidAPIKey }
                    
                    let urlString = "\(baseURL)/chat/completions"
                    guard let url = URL(string: urlString) else { throw AIServiceError.invalidURL }
                    
                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                    
                    let requestMessages = messages.map { RequestMessage(role: $0.role.rawValue, content: $0.content) }
                    let body = ChatRequest(
                        model: model ?? AIServiceConfig.siliconFlowDefaultModel,
                        messages: requestMessages,
                        stream: true
                    )
                    request.httpBody = try JSONEncoder().encode(body)
                    
                    let (bytes, response) = try await URLSession.shared.bytes(for: request)
                    
                    guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                        throw AIServiceError.serverError(statusCode: (response as? HTTPURLResponse)?.statusCode ?? -1, message: "流式请求失败")
                    }
                    
                    for try await line in bytes.lines {
                        if line.hasPrefix("data: ") {
                            let jsonStr = String(line.dropFirst(6))
                            if jsonStr == "[DONE]" { break }
                            if let jsonData = jsonStr.data(using: .utf8),
                               let chunk = try? JSONDecoder().decode(ChatResponse.self, from: jsonData),
                               let text = chunk.choices.first?.delta?.content {
                                continuation.yield(text)
                            }
                        }
                    }
                    
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
}
