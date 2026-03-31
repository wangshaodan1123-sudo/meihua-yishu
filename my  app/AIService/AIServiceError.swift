//
//  AIServiceError.swift
//  my  app
//
//  AI 服务错误定义
//

import Foundation

enum AIServiceError: LocalizedError {
    case invalidAPIKey
    case invalidURL
    case networkError(Error)
    case decodingError(Error)
    case serverError(statusCode: Int, message: String)
    case emptyResponse
    case streamingError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidAPIKey:
            return "API Key 未设置或无效"
        case .invalidURL:
            return "请求 URL 无效"
        case .networkError(let error):
            return "网络错误: \(error.localizedDescription)"
        case .decodingError(let error):
            return "数据解析错误: \(error.localizedDescription)"
        case .serverError(let code, let message):
            return "服务器错误 (\(code)): \(message)"
        case .emptyResponse:
            return "服务器返回了空响应"
        case .streamingError(let message):
            return "流式传输错误: \(message)"
        }
    }
}
