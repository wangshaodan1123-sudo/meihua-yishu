//
//  GeminiProvider.swift
//  my  app
//
//  Gemini API 调用实现
//

import Foundation

class GeminiProvider: AIProvider {
    let providerType: AIProviderType = .gemini
    
    private var apiKey: String { AIServiceConfig.geminiAPIKey }
    private var baseURL: String { AIServiceConfig.geminiBaseURL }
    
    // MARK: - Gemini 请求/响应模型
    
    private struct GeminiRequest: Encodable {
        let contents: [GeminiContent]
        let systemInstruction: GeminiContent?
    }
    
    private struct GeminiContent: Codable {
        let role: String?
        let parts: [GeminiPart]
    }
    
    private struct GeminiPart: Codable {
        let text: String
    }
    
    private struct GeminiResponse: Decodable {
        let candidates: [GeminiCandidate]?
    }
    
    private struct GeminiCandidate: Decodable {
        let content: GeminiContent?
    }
    
    // MARK: - 发送消息
    
    func sendMessage(messages: [ChatMessage], model: String?) async throws -> String {
        guard !apiKey.isEmpty else { throw AIServiceError.invalidAPIKey }
        
        let modelName = model ?? AIServiceConfig.geminiDefaultModel
        let urlString = "\(baseURL)/models/\(modelName):generateContent?key=\(apiKey)"
        
        guard let url = URL(string: urlString) else { throw AIServiceError.invalidURL }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // 转换消息格式
        var systemInstruction: GeminiContent? = nil
        var contents: [GeminiContent] = []
        
        for msg in messages {
            switch msg.role {
            case .system:
                systemInstruction = GeminiContent(role: nil, parts: [GeminiPart(text: msg.content)])
            case .user:
                contents.append(GeminiContent(role: "user", parts: [GeminiPart(text: msg.content)]))
            case .assistant:
                contents.append(GeminiContent(role: "model", parts: [GeminiPart(text: msg.content)]))
            }
        }
        
        let body = GeminiRequest(contents: contents, systemInstruction: systemInstruction)
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIServiceError.networkError(URLError(.badServerResponse))
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorMsg = String(data: data, encoding: .utf8) ?? "未知错误"
            throw AIServiceError.serverError(statusCode: httpResponse.statusCode, message: errorMsg)
        }
        
        let geminiResponse = try JSONDecoder().decode(GeminiResponse.self, from: data)
        
        guard let text = geminiResponse.candidates?.first?.content?.parts.first?.text else {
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
                    
                    let modelName = model ?? AIServiceConfig.geminiDefaultModel
                    let urlString = "\(baseURL)/models/\(modelName):streamGenerateContent?alt=sse&key=\(apiKey)"
                    
                    guard let url = URL(string: urlString) else { throw AIServiceError.invalidURL }
                    
                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    
                    var systemInstruction: GeminiContent? = nil
                    var contents: [GeminiContent] = []
                    
                    for msg in messages {
                        switch msg.role {
                        case .system:
                            systemInstruction = GeminiContent(role: nil, parts: [GeminiPart(text: msg.content)])
                        case .user:
                            contents.append(GeminiContent(role: "user", parts: [GeminiPart(text: msg.content)]))
                        case .assistant:
                            contents.append(GeminiContent(role: "model", parts: [GeminiPart(text: msg.content)]))
                        }
                    }
                    
                    let body = GeminiRequest(contents: contents, systemInstruction: systemInstruction)
                    request.httpBody = try JSONEncoder().encode(body)
                    
                    let (bytes, response) = try await URLSession.shared.bytes(for: request)
                    
                    guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                        throw AIServiceError.serverError(statusCode: (response as? HTTPURLResponse)?.statusCode ?? -1, message: "流式请求失败")
                    }
                    
                    for try await line in bytes.lines {
                        if line.hasPrefix("data: ") {
                            let jsonStr = String(line.dropFirst(6))
                            if let jsonData = jsonStr.data(using: .utf8),
                               let chunk = try? JSONDecoder().decode(GeminiResponse.self, from: jsonData),
                               let text = chunk.candidates?.first?.content?.parts.first?.text {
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
