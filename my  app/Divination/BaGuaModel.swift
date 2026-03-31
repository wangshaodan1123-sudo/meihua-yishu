//
//  BaGuaModel.swift
//  my  app
//
//  八卦、六十四卦基础模型
//

import Foundation

/// 八卦（经卦）
enum BaGua: Int, CaseIterable {
    case qian = 1  // 乾 ☰
    case dui  = 2  // 兑 ☱
    case li   = 3  // 离 ☲
    case zhen = 4  // 震 ☳
    case xun  = 5  // 巽 ☴
    case kan  = 6  // 坎 ☵
    case gen  = 7  // 艮 ☶
    case kun  = 8  // 坤 ☷
    
    /// 卦名
    var name: String {
        switch self {
        case .qian: return "乾"
        case .dui:  return "兑"
        case .li:   return "离"
        case .zhen: return "震"
        case .xun:  return "巽"
        case .kan:  return "坎"
        case .gen:  return "艮"
        case .kun:  return "坤"
        }
    }
    
    /// 卦象符号
    var symbol: String {
        switch self {
        case .qian: return "☰"
        case .dui:  return "☱"
        case .li:   return "☲"
        case .zhen: return "☳"
        case .xun:  return "☴"
        case .kan:  return "☵"
        case .gen:  return "☶"
        case .kun:  return "☷"
        }
    }
    
    /// 五行属性
    var wuXing: String {
        switch self {
        case .qian, .dui: return "金"
        case .li:         return "火"
        case .zhen, .xun: return "木"
        case .kan:        return "水"
        case .gen, .kun:  return "土"
        }
    }
    
    /// 自然象征
    var nature: String {
        switch self {
        case .qian: return "天"
        case .dui:  return "泽"
        case .li:   return "火"
        case .zhen: return "雷"
        case .xun:  return "风"
        case .kan:  return "水"
        case .gen:  return "山"
        case .kun:  return "地"
        }
    }

    /// 三爻（从下到上，1=阳，0=阴）
    /// 乾☰=111, 兑☱=110, 离☲=101, 震☳=100, 巽☴=011, 坎☵=010, 艮☶=001, 坤☷=000
    var yaoLines: [Int] {
        switch self {
        case .qian: return [1, 1, 1]  // ☰ 三阳
        case .dui:  return [1, 1, 0]  // ☱ 初阳中阳上阴
        case .li:   return [1, 0, 1]  // ☲ 初阳中阴上阳
        case .zhen: return [1, 0, 0]  // ☳ 初阳中阴上阴（雷，一阳在下）
        case .xun:  return [0, 1, 1]  // ☴ 初阴中阳上阳（风，一阴在下）
        case .kan:  return [0, 1, 0]  // ☵ 初阴中阳上阴
        case .gen:  return [0, 0, 1]  // ☶ 初阴中阴上阳（山，一阳在上）
        case .kun:  return [0, 0, 0]  // ☷ 三阴
        }
    }
    
    /// 根据余数取卦（余数0当8，即坤）
    static func fromRemainder(_ remainder: Int) -> BaGua {
        let r = remainder == 0 ? 8 : remainder
        return BaGua(rawValue: r) ?? .kun
    }
}

/// 爻的类型
enum YaoType {
    case laoYin    // 老阴 ✕ (变爻，阴变阳)
    case shaoYang  // 少阳 — (不变，阳)
    case shaoYin   // 少阴 -- (不变，阴)
    case laoYang   // 老阳 ○ (变爻，阳变阴)
    
    /// 是否为阳爻
    var isYang: Bool {
        switch self {
        case .shaoYang, .laoYang: return true
        case .shaoYin, .laoYin: return false
        }
    }
    
    /// 是否为动爻（变爻）
    var isChanging: Bool {
        switch self {
        case .laoYin, .laoYang: return true
        case .shaoYin, .shaoYang: return false
        }
    }
    
    /// 变化后的阴阳
    var changedIsYang: Bool {
        switch self {
        case .laoYang: return false  // 阳变阴
        case .laoYin: return true    // 阴变阳
        case .shaoYang: return true
        case .shaoYin: return false
        }
    }
}

/// 六爻卦象结果
struct HexagramResult {
    let upperGua: BaGua       // 上卦（外卦）
    let lowerGua: BaGua       // 下卦（内卦）
    let changingYao: Int       // 动爻位置 (1-6，从下往上)
    let yaoTypes: [YaoType]    // 六爻详情（从下到上）
    
    /// 本卦名称
    var originalName: String {
        "\(upperGua.nature)\(lowerGua.nature) \(hexagramName)"
    }
    
    /// 六十四卦卦名查询
    var hexagramName: String {
        HexagramNames.getName(upper: upperGua, lower: lowerGua)
    }
    
    /// 变卦（所有动爻翻转后的卦）
    var changedHexagram: (upper: BaGua, lower: BaGua) {
        // 每个爻：动爻翻转阴阳，非动爻保持不变
        let lines = yaoTypes.map { $0.changedIsYang ? 1 : 0 }
        
        let lowerLines = Array(lines[0..<3])
        let upperLines = Array(lines[3..<6])
        
        let newLower = BaGua.fromLines(lowerLines)
        let newUpper = BaGua.fromLines(upperLines)
        return (newUpper, newLower)
    }
    
    /// 互卦：取本卦 2、3、4 爻为下卦（内卦），3、4、5 爻为上卦（外卦）
    var mutualHexagram: (upper: BaGua, lower: BaGua) {
        let lines = yaoTypes.map { $0.isYang ? 1 : 0 }
        // lines[0]=1爻, lines[1]=2爻, lines[2]=3爻, lines[3]=4爻, lines[4]=5爻, lines[5]=6爻
        // 下卦(内卦) = 2,3,4爻 → lines[1], lines[2], lines[3]
        // 上卦(外卦) = 3,4,5爻 → lines[2], lines[3], lines[4]
        let lowerLines = [lines[1], lines[2], lines[3]]
        let upperLines = [lines[2], lines[3], lines[4]]
        
        let lower = BaGua.fromLines(lowerLines)
        let upper = BaGua.fromLines(upperLines)
        return (upper, lower)
    }
    
    /// 变卦卦名
    var changedHexagramName: String {
        let c = changedHexagram
        return HexagramNames.getName(upper: c.upper, lower: c.lower)
    }
    
    /// 互卦卦名
    var mutualHexagramName: String {
        let m = mutualHexagram
        return HexagramNames.getName(upper: m.upper, lower: m.lower)
    }
}

extension BaGua {
    /// 根据三爻数组还原八卦
    static func fromLines(_ lines: [Int]) -> BaGua {
        for gua in BaGua.allCases {
            if gua.yaoLines == lines { return gua }
        }
        return .kun
    }
}
