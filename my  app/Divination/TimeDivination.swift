//
//  TimeDivination.swift
//  my  app
//
//  起卦算法
//
//  数字起卦：前两位之和 % 8 = 上卦，后两位之和 % 8 = 下卦
//  时间起卦：小时两位数字之和 % 8 = 上卦，分钟两位数字之和 % 8 = 下卦
//  动爻 = (上卦数 + 下卦数) % 6
//

import Foundation

class TimeDivination {
    
    /// 用四位数字起卦
    static func divineByNumbers(_ digits: String) -> HexagramResult? {
        let nums = digits.compactMap { $0.wholeNumberValue }
        guard nums.count == 4 else { return nil }
        
        let upperSum = nums[0] + nums[1]
        let lowerSum = nums[2] + nums[3]
        
        return buildResult(upperSum: upperSum, lowerSum: lowerSum)
    }
    
    /// 用指定时分起卦
    static func divineByTime(hour: Int, minute: Int) -> HexagramResult {
        let upperSum = hour / 10 + hour % 10
        let lowerSum = minute / 10 + minute % 10
        return buildResult(upperSum: upperSum, lowerSum: lowerSum)
    }
    
    /// 用当前时间起卦
    static func divineByCurrentTime() -> HexagramResult {
        let calendar = Calendar.current
        let now = Date()
        let hour = calendar.component(.hour, from: now)
        let minute = calendar.component(.minute, from: now)
        return divineByTime(hour: hour, minute: minute)
    }
    
    private static func buildResult(upperSum: Int, lowerSum: Int) -> HexagramResult {
        let upperGua = BaGua.fromRemainder(upperSum % 8)
        let lowerGua = BaGua.fromRemainder(lowerSum % 8)
        
        let changingYao = (upperSum + lowerSum) % 6 == 0 ? 6 : (upperSum + lowerSum) % 6
        
        let allLines = lowerGua.yaoLines + upperGua.yaoLines
        var yaoTypes: [YaoType] = []
        for (index, line) in allLines.enumerated() {
            let position = index + 1
            if position == changingYao {
                yaoTypes.append(line == 1 ? .laoYang : .laoYin)
            } else {
                yaoTypes.append(line == 1 ? .shaoYang : .shaoYin)
            }
        }
        
        return HexagramResult(
            upperGua: upperGua, lowerGua: lowerGua,
            changingYao: changingYao, yaoTypes: yaoTypes
        )
    }
}
