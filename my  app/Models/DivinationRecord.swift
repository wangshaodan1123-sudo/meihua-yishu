//
//  DivinationRecord.swift
//  my  app
//
//  卦象历史记录模型
//

import Foundation

enum DivinationType: String, Codable, CaseIterable {
    case time = "时间起卦"
    case number = "数字起卦"
    case coin = "硬币起卦"
}

/// AI 对话消息（用于保存）
struct AIChatRecord: Codable {
    let role: String   // "user" or "assistant"
    let content: String
}

struct DivinationRecord: Identifiable, Codable {
    let id: UUID
    let date: Date
    let type: DivinationType
    let source: String
    let upperGuaRaw: Int
    let lowerGuaRaw: Int
    let changingYao: Int
    let yaoTypeRaws: [Int]
    let hexagramName: String
    let mutualName: String
    let changedName: String
    let mutualUpperRaw: Int
    let mutualLowerRaw: Int
    let changedUpperRaw: Int
    let changedLowerRaw: Int
    var chatHistory: [AIChatRecord]  // AI 对话历史
    
    init(result: HexagramResult, type: DivinationType, source: String, chatHistory: [(role: String, content: String)] = []) {
        self.id = UUID()
        self.date = Date()
        self.type = type
        self.source = source
        self.upperGuaRaw = result.upperGua.rawValue
        self.lowerGuaRaw = result.lowerGua.rawValue
        self.changingYao = result.changingYao
        self.yaoTypeRaws = result.yaoTypes.map { yao in
            switch yao {
            case .laoYin: return 0
            case .shaoYang: return 1
            case .shaoYin: return 2
            case .laoYang: return 3
            }
        }
        self.hexagramName = result.hexagramName
        let m = result.mutualHexagram
        self.mutualName = result.mutualHexagramName
        self.mutualUpperRaw = m.upper.rawValue
        self.mutualLowerRaw = m.lower.rawValue
        let c = result.changedHexagram
        self.changedName = result.changedHexagramName
        self.changedUpperRaw = c.upper.rawValue
        self.changedLowerRaw = c.lower.rawValue
        self.chatHistory = chatHistory.map { AIChatRecord(role: $0.role, content: $0.content) }
    }
    
    var upperGua: BaGua { BaGua(rawValue: upperGuaRaw) ?? .kun }
    var lowerGua: BaGua { BaGua(rawValue: lowerGuaRaw) ?? .kun }
    var mutualUpper: BaGua { BaGua(rawValue: mutualUpperRaw) ?? .kun }
    var mutualLower: BaGua { BaGua(rawValue: mutualLowerRaw) ?? .kun }
    var changedUpper: BaGua { BaGua(rawValue: changedUpperRaw) ?? .kun }
    var changedLower: BaGua { BaGua(rawValue: changedLowerRaw) ?? .kun }
    
    var dateFormatted: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return f.string(from: date)
    }
}
